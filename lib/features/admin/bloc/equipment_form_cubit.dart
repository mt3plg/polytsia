import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/data/models/models.dart';
import '../../../core/data/repositories/booking_repository.dart';
import '../../../core/data/repositories/data_failure.dart';
import '../../../core/data/repositories/equipment_repository.dart';
import '../../../core/services/analytics_service.dart';
import '../../../core/services/clock.dart';
import '../../../core/theme/app_colors.dart';

part 'equipment_form_state.dart';

// перевірки полів обладнання: їх використовує і Form на екрані, і cubit перед збереженням
abstract final class EquipmentValidators {
  // дві літери, дефіс, чотири цифри: ФТ-0142, VR-0004
  static final codePattern = RegExp(r'^[A-ZА-ЯІЇЄҐ]{2}-\d{4}$');

  static String? name(String? v) {
    final value = v?.trim() ?? '';
    if (value.isEmpty) return 'Вкажіть назву';
    if (value.length < 2) return 'Закоротка назва';
    if (value.length > 40) return 'Не більше 40 символів';
    return null;
  }

  static String? code(String? v) {
    final value = v?.trim().toUpperCase() ?? '';
    if (value.isEmpty) return 'Вкажіть інвентарний номер';
    if (!codePattern.hasMatch(value)) return 'Формат: ФТ-0142';
    return null;
  }

  static String? room(String? v) => (v?.trim().isEmpty ?? true) ? 'Вкажіть місце видачі' : null;

  static String? category(String? v) {
    final value = v?.trim() ?? '';
    if (value.isEmpty) return 'Оберіть категорію';
    if (value.length > 24) return 'Не більше 24 символів';
    return null;
  }
}

// створення, редагування і видалення речі в каталозі (для лаборанта)
class EquipmentFormCubit extends Cubit<EquipmentFormState> {
  EquipmentFormCubit({
    required EquipmentRepository equipmentRepository,
    required BookingRepository bookingRepository,
    Equipment? initial,
    this._clock = const Clock(),
    AnalyticsService? analytics,
  }) : _equipment = equipmentRepository,
       _bookings = bookingRepository,
       _analytics = analytics ?? const AnalyticsService.disabled(),
       super(EquipmentFormState(draft: initial ?? EquipmentFormState.blank, isNew: initial == null));

  final EquipmentRepository _equipment;
  final BookingRepository _bookings;
  final Clock _clock;
  final AnalyticsService _analytics;

  // відтінки для нових «фото», поки немає камери і storage
  static const _photoTints = [
    AppColors.sky,
    AppColors.sand,
    AppColors.sage,
    AppColors.lilac,
    AppColors.blush,
    AppColors.stone,
  ];

  void _edit(Equipment draft) => emit(state.copyWith(draft: draft, dirty: true, error: () => null));

  void setName(String v) => _edit(state.draft.copyWith(name: v));

  void setCategory(String v, {String? illustration}) =>
      _edit(state.draft.copyWith(category: v.trim(), illustration: illustration));

  void setCode(String v) => _edit(state.draft.copyWith(code: v.trim().toUpperCase()));

  void setSummary(String v) => _edit(state.draft.copyWith(summary: v));

  // комплектація вводиться через кому
  void setKit(String v) =>
      _edit(state.draft.copyWith(kit: v.split(',').map((s) => s.trim()).where((s) => s.isNotEmpty).toList()));

  void setRoom(String v) => _edit(state.draft.copyWith(room: v));

  void setIllustration(String kind) => _edit(state.draft.copyWith(illustration: kind));

  void changeMaxDays(int delta) {
    final next = (state.draft.maxDays + delta).clamp(1, 14);
    if (next != state.draft.maxDays) _edit(state.draft.copyWith(maxDays: next));
  }

  void setRequiresApproval(bool v) => _edit(state.draft.copyWith(requiresApproval: v));

  // сервіс без дати не буває: за замовчуванням тиждень
  void setState(EquipmentState s) {
    final now = _clock.now();
    _edit(
      state.draft.copyWith(
        state: s,
        serviceUntil: () => s == EquipmentState.service
            ? (state.draft.serviceUntil ?? DateTime(now.year, now.month, now.day + 7))
            : null,
      ),
    );
  }

  void setServiceUntil(DateTime d) => _edit(state.draft.copyWith(serviceUntil: () => d));

  void addPhoto() {
    final photos = state.draft.photos;
    if (photos.length >= Equipment.maxPhotos) return;
    final tint = _photoTints.firstWhere((c) => !photos.contains(c), orElse: () => _photoTints[photos.length % 6]);
    _edit(state.draft.copyWith(photos: [...photos, tint], background: photos.isEmpty ? tint : null));
  }

  void removePhoto(int index) {
    final photos = [...state.draft.photos]..removeAt(index);
    // перше фото — обкладинка в каталозі
    _edit(state.draft.copyWith(photos: photos, background: photos.isEmpty ? null : photos.first));
  }

  Future<void> save() async {
    final d = state.draft;
    final invalid =
        EquipmentValidators.name(d.name) ??
        EquipmentValidators.category(d.category) ??
        EquipmentValidators.code(d.code) ??
        EquipmentValidators.room(d.room);
    if (invalid != null) return emit(state.copyWith(error: () => invalid));
    if (state.status == EquipmentFormStatus.saving) return;
    emit(state.copyWith(status: EquipmentFormStatus.saving, error: () => null));
    final clean = d.copyWith(name: d.name.trim(), room: d.room.trim(), summary: d.summary.trim());
    try {
      if (state.isNew) {
        await _equipment.create(clean);
        _analytics.event('equipment_created');
      } else {
        await _equipment.update(clean);
        _analytics.event('equipment_updated');
      }
      emit(state.copyWith(status: EquipmentFormStatus.saved, dirty: false));
    } on DataFailure catch (e) {
      emit(state.copyWith(status: EquipmentFormStatus.editing, error: () => e.message));
    }
  }

  // видалення не дозволяємо, поки на річ є майбутні чи поточні бронювання
  Future<void> delete() async {
    if (state.isNew || state.status == EquipmentFormStatus.deleting) return;
    emit(state.copyWith(status: EquipmentFormStatus.deleting, error: () => null));
    final now = _clock.now();
    final all = await _bookings.watchAll().first;
    // видане й не повернуте теж тримає річ, навіть якщо термін минув
    final blocking = all
        .where(
          (b) =>
              b.equipmentId == state.draft.id &&
              b.status.isOpen &&
              (b.end.isAfter(now) || b.status == BookingStatus.issued),
        )
        .length;
    if (blocking > 0) {
      return emit(
        state.copyWith(
          status: EquipmentFormStatus.editing,
          error: () => 'Є відкриті бронювання ($blocking). Спершу скасуйте їх або зачекайте завершення.',
        ),
      );
    }
    try {
      await _equipment.delete(state.draft.id);
      _analytics.event('equipment_deleted');
      emit(state.copyWith(status: EquipmentFormStatus.deleted, dirty: false));
    } on DataFailure catch (e) {
      emit(state.copyWith(status: EquipmentFormStatus.editing, error: () => e.message));
    }
  }
}
