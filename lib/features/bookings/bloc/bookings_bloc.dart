import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/data/models/models.dart';
import '../../../core/data/repositories/booking_repository.dart';
import '../../../core/data/repositories/data_failure.dart';
import '../../../core/data/repositories/equipment_repository.dart';
import '../../../core/services/analytics_service.dart';
import '../../../core/services/clock.dart';
import '../../../core/utils/dates.dart';

part 'bookings_event.dart';
part 'bookings_state.dart';

// мої бронювання: списки за вкладками, скасування і продовження
class BookingsBloc extends Bloc<BookingsEvent, BookingsState> {
  BookingsBloc({
    required BookingRepository bookingRepository,
    required EquipmentRepository equipmentRepository,
    Clock clock = const Clock(),
    AnalyticsService? analytics,
  }) : _bookings = bookingRepository,
       _equipment = equipmentRepository,
       _clock = clock,
       _analytics = analytics ?? const AnalyticsService.disabled(),
       super(BookingsState(now: clock.now())) {
    on<BookingsUserChanged>(_onUserChanged, transformer: restartable());
    on<BookingCancelRequested>(_onCancel, transformer: droppable());
    on<BookingExtendRequested>(_onExtend, transformer: droppable());
    on<BookingsClockTicked>((event, emit) => emit(state.copyWith(now: _clock.now())));
  }

  final BookingRepository _bookings;
  final EquipmentRepository _equipment;
  final Clock _clock;
  final AnalyticsService _analytics;

  Future<void> _onUserChanged(BookingsUserChanged event, Emitter<BookingsState> emit) async {
    final user = event.user;
    if (user == null) return emit(BookingsState(now: _clock.now()));
    emit(BookingsState(status: BookingsStatus.loading, userId: user.uid, now: _clock.now()));
    // одразу після реєстрації firebase ще не знає імені — демо-бронювання додамо, коли воно з’явиться,
    // інакше лаборант бачив би в заявках частину пошти замість імені
    if (user.displayName?.trim().isNotEmpty ?? false) await _bookings.seedDemo(user);
    await Future.wait([
      emit.onEach<List<Booking>>(
        _bookings.watchAll(),
        onData: (all) => emit(state.copyWith(status: BookingsStatus.ready, all: all, now: _clock.now())),
        onError: (_, _) => emit(state.copyWith(status: BookingsStatus.failure)),
      ),
      emit.onEach<List<Equipment>>(
        _equipment.watchAll(),
        onData: (items) => emit(state.copyWith(equipment: {for (final e in items) e.id: e})),
      ),
    ]);
  }

  Future<void> _onCancel(BookingCancelRequested event, Emitter<BookingsState> emit) async {
    final b = state.byId(event.id);
    if (b == null) return;
    if (b.status != BookingStatus.pending && b.status != BookingStatus.confirmed) {
      return emit(state.withNotice('Видане бронювання скасувати не можна — поверніть обладнання.', error: true));
    }
    try {
      await _bookings.setStatus(b.id, BookingStatus.cancelled);
      _analytics.event('booking_cancelled');
      emit(state.withNotice('Бронювання скасовано. ${state.equipmentOf(b).name} доступний іншим.'));
    } on DataFailure catch (e) {
      emit(state.withNotice(e.message, error: true));
    }
  }

  // продовжити видане чи підтверджене, якщо наступний інтервал вільний і не вийдемо за ліміт
  Future<void> _onExtend(BookingExtendRequested event, Emitter<BookingsState> emit) async {
    final b = state.byId(event.id);
    if (b == null || !b.status.isOpen) return;
    final e = state.equipmentOf(b);
    final newEnd = b.end.add(event.by);
    if (newEnd.difference(b.start) > Duration(days: e.maxDays)) {
      return emit(
        state.withNotice('Не можна продовжити: ліміт для цієї речі — ${Dates.days(e.maxDays)}.', error: true),
      );
    }
    try {
      await _bookings.update(b.copyWith(end: newEnd));
      _analytics.event('booking_extended', {'minutes': event.by.inMinutes});
      emit(state.withNotice('Продовжено до ${Dates.time(newEnd)}.'));
    } on BookingConflict {
      emit(state.withNotice('Наступний час уже заброньовано, продовжити не вийде.', error: true));
    } on DataFailure catch (e) {
      emit(state.withNotice(e.message, error: true));
    }
  }
}
