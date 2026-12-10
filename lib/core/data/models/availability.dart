import 'package:equatable/equatable.dart';

import 'booking.dart';
import 'equipment.dart';

enum AvailabilityKind { free, busy, service, decommissioned }

// чи можна взяти річ зараз — рахується з її стану і бронювань
class Availability extends Equatable {
  const Availability(this.kind, {this.until});

  final AvailabilityKind kind;

  // free — вільно до (наступне бронювання сьогодні), busy — зайнято до, service — сервіс до
  final DateTime? until;

  bool get isFree => kind == AvailabilityKind.free;

  static Availability of(Equipment e, Iterable<Booking> bookings, DateTime now) {
    if (e.state == EquipmentState.decommissioned) return const Availability(AvailabilityKind.decommissioned);
    if (e.state == EquipmentState.service) return Availability(AvailabilityKind.service, until: e.serviceUntil);
    final mine = bookings.where((b) => b.equipmentId == e.id && b.status.isOpen).toList()
      ..sort((a, b) => a.start.compareTo(b.start));
    for (final b in mine) {
      // видане й не повернуте тримає річ навіть після кінця
      final holds = b.status == BookingStatus.issued || b.status == BookingStatus.confirmed;
      if (holds && !b.start.isAfter(now) && (b.end.isAfter(now) || b.status == BookingStatus.issued)) {
        return Availability(AvailabilityKind.busy, until: b.end);
      }
    }
    final endOfDay = DateTime(now.year, now.month, now.day + 1);
    final next = mine.where((b) => b.start.isAfter(now) && b.start.isBefore(endOfDay)).firstOrNull;
    return Availability(AvailabilityKind.free, until: next?.start);
  }

  @override
  List<Object?> get props => [kind, until];
}
