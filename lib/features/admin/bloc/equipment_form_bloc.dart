import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/data/models/models.dart';
import '../../../core/data/repositories/booking_repository.dart';
import '../../../core/data/repositories/category_repository.dart';
import '../../../core/data/repositories/data_failure.dart';
import '../../../core/data/repositories/equipment_repository.dart';
import '../../../core/data/repositories/media_repository.dart';
import '../../../core/services/analytics_service.dart';
import '../../../core/services/clock.dart';
import '../../../core/theme/app_colors.dart';

part 'equipment_form_event.dart';
part 'equipment_form_state.dart';

// перевірки полів обладнання: їх використовує і Form на екрані, і блок перед збереженням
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

// створення, редагування і видалення речі в каталозі (для лаборанта, фв-12 і фв-14).
// фото вибираються на пристрої, а у firebase storage потрапляють лише під час збереження:
// якщо форму закрили без збереження, у сховищі не лишається зайвих файлів
class EquipmentFormBloc extends Bloc<EquipmentFormEvent, EquipmentFormState> {
  EquipmentFormBloc({
    required EquipmentRepository equipmentRepository,
    required BookingRepository bookingRepository,
    required MediaRepository mediaRepository,
    required CategoryRepository categoryRepository,
    required this._responsible,
    Set<String> knownCategories = const {},
    Equipment? initial,
    this._clock = const Clock(),
    AnalyticsService? analytics,
  }) : _equipment = equipmentRepository,
       _bookings = bookingRepository,
       _media = mediaRepository,
       _categories = categoryRepository,
       _known = knownCategories,
       _analytics = analytics ?? const AnalyticsService.disabled(),
       super(EquipmentFormState.initial(initial)) {
    on<EquipmentNameChanged>((e, emit) => _edit(emit, state.draft.copyWith(name: e.name)));
    on<EquipmentCategoryChanged>(
      (e, emit) => _edit(emit, state.draft.copyWith(category: e.category.trim(), illustration: e.illustration)),
    );
    on<EquipmentCodeChanged>((e, emit) => _edit(emit, state.draft.copyWith(code: e.code.trim().toUpperCase())));
    on<EquipmentSummaryChanged>((e, emit) => _edit(emit, state.draft.copyWith(summary: e.summary)));
    on<EquipmentKitChanged>(
      (e, emit) => _edit(
        emit,
        state.draft.copyWith(kit: e.kit.split(',').map((s) => s.trim()).where((s) => s.isNotEmpty).toList()),
      ),
    );
    on<EquipmentRoomChanged>((e, emit) => _edit(emit, state.draft.copyWith(room: e.room)));
    on<EquipmentIllustrationChanged>((e, emit) => _edit(emit, state.draft.copyWith(illustration: e.kind)));
    on<EquipmentMaxDaysStepped>(_onMaxDays);
    on<EquipmentApprovalToggled>((e, emit) => _edit(emit, state.draft.copyWith(requiresApproval: e.requiresApproval)));
    on<EquipmentStateChanged>(_onState);
    on<EquipmentServiceUntilChanged>((e, emit) => _edit(emit, state.draft.copyWith(serviceUntil: () => e.date)));
    on<EquipmentPhotoAdded>(_onPhotoAdded);
    on<EquipmentPhotoRemoved>(_onPhotoRemoved);
    // droppable: друге натискання «Зберегти» під час завантаження ігнорується
    on<EquipmentSaveRequested>(_onSave, transformer: droppable());
    on<EquipmentDeleteRequested>(_onDelete, transformer: droppable());
  }

  final EquipmentRepository _equipment;
  final BookingRepository _bookings;
  final MediaRepository _media;
  final CategoryRepository _categories;

  // категорії, які вже є в колекції categories
  final Set<String> _known;
  final String _responsible;
  final Clock _clock;
  final AnalyticsService _analytics;

  void _edit(Emitter<EquipmentFormState> emit, Equipment draft) =>
      emit(state.copyWith(draft: draft, dirty: true, error: () => null));

  void _onMaxDays(EquipmentMaxDaysStepped e, Emitter<EquipmentFormState> emit) {
    final next = (state.draft.maxDays + e.delta).clamp(1, 14);
    if (next != state.draft.maxDays) _edit(emit, state.draft.copyWith(maxDays: next));
  }

  // сервіс без дати не буває: за замовчуванням тиждень
  void _onState(EquipmentStateChanged e, Emitter<EquipmentFormState> emit) {
    final now = _clock.now();
    _edit(
      emit,
      state.draft.copyWith(
        state: e.state,
        serviceUntil: () => e.state == EquipmentState.service
            ? (state.draft.serviceUntil ?? DateTime(now.year, now.month, now.day + 7))
            : null,
      ),
    );
  }

  void _onPhotoAdded(EquipmentPhotoAdded e, Emitter<EquipmentFormState> emit) {
    if (!state.canAddPhoto) return;
    emit(state.copyWith(photos: [...state.photos, FormPhoto.local(e.localPath)], dirty: true, error: () => null));
  }

  void _onPhotoRemoved(EquipmentPhotoRemoved e, Emitter<EquipmentFormState> emit) {
    if (e.index < 0 || e.index >= state.photos.length) return;
    final photo = state.photos[e.index];
    emit(
      state.copyWith(
        photos: [...state.photos]..removeAt(e.index),
        removed: [...state.removed, ?photo.remote],
        dirty: true,
        error: () => null,
      ),
    );
  }

  Future<void> _onSave(EquipmentSaveRequested e, Emitter<EquipmentFormState> emit) async {
    final d = state.draft;
    final invalid =
        EquipmentValidators.name(d.name) ??
        EquipmentValidators.category(d.category) ??
        EquipmentValidators.code(d.code) ??
        EquipmentValidators.room(d.room);
    if (invalid != null) return emit(state.copyWith(error: () => invalid));
    emit(state.copyWith(status: EquipmentFormStatus.saving, error: () => null));

    // нова річ отримує id ще до запису: під ним у сховищі лежатимуть її фото
    final id = state.isNew ? _equipment.newId() : d.id;
    final fresh = <MediaFile>[];
    try {
      final photos = <MediaFile>[];
      for (final p in state.photos) {
        if (p.remote case final remote?) {
          photos.add(remote);
        } else {
          final uploaded = await _media.uploadPhoto(p.localPath!, folder: 'equipment/$id');
          fresh.add(uploaded);
          photos.add(uploaded);
        }
      }
      final clean = d.copyWith(
        id: id,
        name: d.name.trim(),
        room: d.room.trim(),
        summary: d.summary.trim(),
        photos: photos,
        responsible: _responsible,
      );
      // нову категорію, введену у формі, додаємо в колекцію з ілюстрацією цієї речі як іконкою
      if (!_known.contains(clean.category)) {
        await _categories.create(name: clean.category, icon: clean.illustration);
      }
      if (state.isNew) {
        await _equipment.create(clean);
        _analytics.event('equipment_created');
      } else {
        await _equipment.update(clean);
        _analytics.event('equipment_updated');
      }
      // запис уже зроблено, тепер можна прибрати зі сховища фото, які видалили у формі
      await _deleteQuietly(state.removed);
      emit(
        state.copyWith(
          draft: clean,
          photos: [for (final p in photos) FormPhoto.remote(p)],
          removed: const [],
          status: EquipmentFormStatus.saved,
          dirty: false,
        ),
      );
    } on DataFailure catch (err) {
      // запис не вдався — щойно завантажені фото нікому не належать
      await _deleteQuietly(fresh);
      emit(state.copyWith(status: EquipmentFormStatus.editing, error: () => err.message));
    }
  }

  // видалення не дозволяємо, поки на річ є майбутні чи поточні бронювання
  Future<void> _onDelete(EquipmentDeleteRequested e, Emitter<EquipmentFormState> emit) async {
    if (state.isNew) return;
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
      await _deleteQuietly([...state.draft.photos, ...state.removed]);
      _analytics.event('equipment_deleted');
      emit(state.copyWith(status: EquipmentFormStatus.deleted, dirty: false));
    } on DataFailure catch (err) {
      emit(state.copyWith(status: EquipmentFormStatus.editing, error: () => err.message));
    }
  }

  // зайвий файл у сховищі не має зривати збереження: якщо не вийшло, просто йдемо далі
  Future<void> _deleteQuietly(Iterable<MediaFile> files) async {
    for (final f in files) {
      try {
        await _media.delete(f);
      } on DataFailure {
        // файл лишиться в сховищі, на роботу застосунку це не впливає
      }
    }
  }
}
