import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/data/models/models.dart';
import '../../../core/data/repositories/booking_repository.dart';
import '../../../core/data/repositories/data_failure.dart';
import '../../../core/data/storage/preferences_store.dart';
import '../../../core/services/analytics_service.dart';
import '../../../core/services/clock.dart';
import '../../../core/utils/dates.dart';

part 'booking_form_state.dart';

// аркуш «Бронювання»: і нове, і зміна наявного. перетини перевіряються наживо,
// бо cubit підписаний на всі бронювання цієї речі
class BookingFormCubit extends Cubit<BookingFormState> {
  BookingFormCubit({
    required this._repository,
    required Equipment equipment,
    required AppUser user,
    this._userGroup = '',
    Booking? editing,
    PreferencesStore? preferences,
    Clock clock = const Clock(),
    AnalyticsService? analytics,
  }) : _user = user,
       _preferences = preferences,
       _clock = clock,
       _analytics = analytics ?? const AnalyticsService.disabled(),
       super(
         BookingFormState.initial(
           equipment: equipment,
           editing: editing,
           now: clock.now(),
           remind: editing?.remind ?? preferences?.remindByDefault(user.uid) ?? true,
         ),
       ) {
    _sub = _repository.watchAll().listen((all) {
      final others = all.where((b) => b.equipmentId == equipment.id && b.status.isOpen && b.id != editing?.id).toList()
        ..sort((a, b) => a.start.compareTo(b.start));
      final first = !_loaded;
      _loaded = true;
      emit(state.copyWith(others: others, now: _clock.now()));
      // для нового бронювання одразу пропонуємо перший вільний інтервал
      if (first && editing == null) _pickFreeSlot(state.day);
    });
  }

  final BookingRepository _repository;
  final AppUser _user;
  final String _userGroup;
  final PreferencesStore? _preferences;
  final Clock _clock;
  final AnalyticsService _analytics;
  late final StreamSubscription<List<Booking>> _sub;
  var _loaded = false;

  static const dayStart = 8;
  static const dayEnd = 20;

  void selectDay(DateTime day) {
    final d = Dates.dateOnly(day);
    final duration = state.duration;
    final start = DateTime(d.year, d.month, d.day, state.start.hour, state.start.minute);
    emit(state.copyWith(day: d, start: start, end: start.add(duration), error: () => null));
    // той самий час у новий день зайнятий або вже минув — шукаємо вільний
    if (state.conflicts.isNotEmpty || state.startsInPast) _pickFreeSlot(d);
  }

  // новий початок, тривалість зберігається
  void setStart(DateTime start) {
    final duration = state.duration;
    emit(state.copyWith(start: start, end: start.add(duration), error: () => null));
  }

  void setEnd(DateTime end) => emit(state.copyWith(end: end, error: () => null));

  void setPurpose(String purpose) => emit(state.copyWith(purpose: purpose));

  void setNote(String note) => emit(state.copyWith(note: note));

  void setRemind(bool value) => emit(state.copyWith(remind: value));

  Future<void> submit() async {
    if (!state.canSubmit) return;
    emit(state.copyWith(status: BookingFormStatus.submitting, error: () => null));
    final e = state.equipment;
    // після зміни часу заявку знову має підтвердити лаборант
    var status = e.requiresApproval ? BookingStatus.pending : BookingStatus.confirmed;
    try {
      final editing = state.editing;
      if (editing == null) {
        await _repository.create(
          Booking(
            id: '',
            equipmentId: e.id,
            userId: _user.uid,
            userName: _user.name,
            userGroup: _userGroup,
            start: state.start,
            end: state.end,
            purpose: state.purpose,
            note: state.note.trim(),
            remind: state.remind,
            status: status,
            createdAt: _clock.now(),
          ),
        );
        _analytics.event('booking_created', {'equipment': e.id});
      } else {
        final timeChanged = editing.start != state.start || editing.end != state.end;
        if (!timeChanged || editing.status == BookingStatus.issued) status = editing.status;
        await _repository.update(
          editing.copyWith(
            start: state.start,
            end: state.end,
            purpose: state.purpose,
            note: state.note.trim(),
            remind: state.remind,
            status: status,
          ),
        );
        _analytics.event('booking_updated', {'equipment': e.id});
      }
      await _preferences?.setRemindByDefault(_user.uid, state.remind);
      emit(state.copyWith(status: BookingFormStatus.success, resultStatus: status));
    } on DataFailure catch (err) {
      emit(state.copyWith(status: BookingFormStatus.editing, error: () => err.message));
    }
  }

  // перший вільний інтервал тієї ж тривалості між 08:00 і 20:00, не раніше «зараз»
  void _pickFreeSlot(DateTime day) {
    final now = _clock.now();
    final duration = state.duration;
    var t = DateTime(day.year, day.month, day.day, dayStart);
    final last = DateTime(day.year, day.month, day.day, dayEnd).subtract(duration);
    while (!t.isAfter(last)) {
      final end = t.add(duration);
      final free = !t.isBefore(now) && !state.others.any((b) => b.overlaps(t, end));
      if (free) {
        emit(state.copyWith(start: t, end: end));
        return;
      }
      t = t.add(const Duration(minutes: 30));
    }
  }

  @override
  Future<void> close() async {
    await _sub.cancel();
    return super.close();
  }
}
