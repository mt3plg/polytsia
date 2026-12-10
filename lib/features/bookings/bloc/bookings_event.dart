part of 'bookings_bloc.dart';

sealed class BookingsEvent {
  const BookingsEvent();
}

// увійшов користувач (null — вийшов)
final class BookingsUserChanged extends BookingsEvent {
  const BookingsUserChanged(this.user);

  final AppUser? user;
}

final class BookingCancelRequested extends BookingsEvent {
  const BookingCancelRequested(this.id);

  final String id;
}

final class BookingExtendRequested extends BookingsEvent {
  const BookingExtendRequested(this.id, {this.by = const Duration(hours: 1)});

  final String id;
  final Duration by;
}

final class BookingsClockTicked extends BookingsEvent {
  const BookingsClockTicked();
}
