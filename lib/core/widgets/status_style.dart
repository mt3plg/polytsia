import 'package:material_ui/material_ui.dart';

import '../data/models/models.dart';
import '../theme/app_colors.dart';
import '../utils/dates.dart';

// колір статусу бронювання: зелений — гаразд, бурштин — чекає, помаранчевий — на руках, червоний — ні
Color bookingStatusColor(BookingStatus s) => switch (s) {
  BookingStatus.pending => AppColors.warn,
  BookingStatus.confirmed => AppColors.ok,
  BookingStatus.issued => AppColors.accent,
  BookingStatus.completed => AppColors.ink2,
  BookingStatus.cancelled => AppColors.ink3,
  BookingStatus.rejected => AppColors.bad,
};

// підпис доступності для карток: «Вільно», «До 17:00», «Сервіс до 20.11»
({String label, Color color}) availabilityLabel(Availability a, DateTime now) {
  String when(DateTime d) =>
      Dates.sameDay(d, now) ? Dates.time(d) : '${Dates.weekdaysShort[d.weekday - 1]}, ${Dates.time(d)}';
  return switch (a.kind) {
    AvailabilityKind.free => (label: 'Вільно', color: AppColors.ok),
    AvailabilityKind.busy => (label: 'До ${when(a.until!)}', color: AppColors.warn),
    AvailabilityKind.service => (
      label: a.until == null ? 'Сервіс' : 'Сервіс до ${a.until!.day}.${Dates.two(a.until!.month)}',
      color: AppColors.bad,
    ),
    AvailabilityKind.decommissioned => (label: 'Списано', color: AppColors.ink3),
  };
}
