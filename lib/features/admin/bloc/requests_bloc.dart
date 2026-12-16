import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/data/models/models.dart';
import '../../../core/data/repositories/booking_repository.dart';
import '../../../core/data/repositories/data_failure.dart';
import '../../../core/data/repositories/equipment_repository.dart';
import '../../../core/data/repositories/notification_repository.dart';
import '../../../core/services/clock.dart';
import '../../../core/utils/dates.dart';
import '../../../core/utils/scan_codes.dart';

part 'requests_event.dart';
part 'requests_state.dart';

// заявки для лаборанта: підтвердити чи відхилити, потім видати й прийняти повернення
class RequestsBloc extends Bloc<RequestsEvent, RequestsState> {
  RequestsBloc({
    required BookingRepository bookingRepository,
    required EquipmentRepository equipmentRepository,
    required NotificationRepository notificationRepository,
    Clock clock = const Clock(),
  }) : _bookings = bookingRepository,
       _equipment = equipmentRepository,
       _notifications = notificationRepository,
       _clock = clock,
       super(RequestsState(now: clock.now())) {
    on<RequestsSubscriptionRequested>(_onSubscriptionRequested, transformer: restartable());
    // кожна дія — над своєю заявкою, тож обробляємо їх по черзі
    on<RequestDecisionMade>(_onDecision, transformer: sequential());
    on<RequestScanned>(_onScanned);
  }

  final BookingRepository _bookings;
  final EquipmentRepository _equipment;
  final NotificationRepository _notifications;
  final Clock _clock;

  Future<void> _onSubscriptionRequested(RequestsSubscriptionRequested event, Emitter<RequestsState> emit) async {
    emit(state.copyWith(status: RequestsStatus.loading));
    await Future.wait([
      emit.onEach<List<Booking>>(
        _bookings.watchAll(),
        onData: (all) => emit(state.copyWith(status: RequestsStatus.ready, all: all, now: _clock.now())),
      ),
      emit.onEach<List<Equipment>>(
        _equipment.watchAll(),
        onData: (items) => emit(state.copyWith(equipment: {for (final e in items) e.id: e})),
      ),
    ]);
  }

  // qr з пропуску, id або короткий код BK-… → видача підтвердженого бронювання
  void _onScanned(RequestScanned event, Emitter<RequestsState> emit) {
    final raw = event.raw.trim();
    final id = ScanCodes.bookingId(raw);
    final b =
        state.byId(id ?? raw) ?? state.all.where((x) => ScanCodes.bookingShort(x.id) == raw.toUpperCase()).firstOrNull;
    String? problem;
    if (b == null) {
      problem = 'Бронювання за цим кодом не знайдено';
    } else if (b.status == BookingStatus.pending) {
      problem = 'Заявку ще не підтверджено';
    } else if (b.status == BookingStatus.issued) {
      problem = 'Уже видано: ${state.equipmentName(b)} · ${b.userName}';
    } else if (b.status != BookingStatus.confirmed) {
      problem = 'Бронювання має статус «${b.status.label}» — видати не можна';
    }
    if (problem != null) {
      return emit(state.copyWith(notice: RequestsNotice(problem, error: true, seq: state.nextSeq)));
    }
    add(RequestDecisionMade(b!.id, RequestDecision.issue));
  }

  Future<void> _onDecision(RequestDecisionMade event, Emitter<RequestsState> emit) async {
    final b = state.byId(event.id);
    if (b == null) return;
    final (next, verb) = switch (event.decision) {
      RequestDecision.approve => (BookingStatus.confirmed, 'Підтверджено'),
      RequestDecision.reject => (BookingStatus.rejected, 'Відхилено'),
      RequestDecision.issue => (BookingStatus.issued, 'Видано'),
      RequestDecision.complete => (BookingStatus.completed, 'Повернення прийнято'),
    };
    emit(state.copyWith(busy: {...state.busy, b.id}));
    try {
      await _bookings.setStatus(b.id, next, reason: event.reason);
      final name = state.equipmentName(b);
      // власник дізнається про рішення зі сповіщення
      if (next == BookingStatus.confirmed || next == BookingStatus.rejected) {
        final when = '${Dates.weekdayDayMonth(b.start)}, ${Dates.time(b.start)}–${Dates.time(b.end)}';
        await _notifications.add(
          AppNotification(
            id: 'n-${b.id}-${next.name}',
            userId: b.userId,
            kind: next == BookingStatus.confirmed ? NotificationKind.confirmed : NotificationKind.rejected,
            title: next.label,
            body: next == BookingStatus.confirmed ? '$name на $when.' : '$name: ${event.reason ?? 'заявку відхилено'}.',
            createdAt: _clock.now(),
            bookingId: b.id,
          ),
        );
      }
      emit(
        state.copyWith(
          busy: {...state.busy}..remove(b.id),
          notice: RequestsNotice('$verb: $name · ${b.userName}', seq: state.nextSeq),
        ),
      );
    } on DataFailure catch (e) {
      emit(
        state.copyWith(
          busy: {...state.busy}..remove(b.id),
          notice: RequestsNotice(e.message, error: true, seq: state.nextSeq),
        ),
      );
    }
  }
}
