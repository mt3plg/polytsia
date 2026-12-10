part of 'booking_form_cubit.dart';

enum BookingFormStatus { editing, submitting, success }

class BookingFormState extends Equatable {
  const BookingFormState({
    required this.equipment,
    required this.day,
    required this.start,
    required this.end,
    required this.now,
    this.editing,
    this.purpose = 'Навчання',
    this.note = '',
    this.remind = true,
    this.others = const [],
    this.status = BookingFormStatus.editing,
    this.error,
    this.resultStatus,
  });

  factory BookingFormState.initial({
    required Equipment equipment,
    required DateTime now,
    required bool remind,
    Booking? editing,
  }) {
    if (editing != null) {
      return BookingFormState(
        equipment: equipment,
        editing: editing,
        day: Dates.dateOnly(editing.start),
        start: editing.start,
        end: editing.end,
        now: now,
        purpose: editing.purpose,
        note: editing.note,
        remind: editing.remind,
      );
    }
    // після 18:00 пропонуємо завтра
    final day = Dates.dateOnly(now.hour >= 18 ? now.add(const Duration(days: 1)) : now);
    final start = DateTime(day.year, day.month, day.day, 10);
    return BookingFormState(
      equipment: equipment,
      day: day,
      start: start,
      end: start.add(const Duration(hours: 2)),
      now: now,
      remind: remind,
    );
  }

  final Equipment equipment;

  // null — нове бронювання
  final Booking? editing;
  final DateTime day;
  final DateTime start;
  final DateTime end;
  final DateTime now;
  final String purpose;
  final String note;
  final bool remind;

  // інші відкриті бронювання цієї речі
  final List<Booking> others;
  final BookingFormStatus status;
  final String? error;

  // з яким статусом записали (очікує чи одразу підтверджено)
  final BookingStatus? resultStatus;

  bool get isEditing => editing != null;
  Duration get duration => end.difference(start);

  // тиждень для стрічки днів
  List<DateTime> get days {
    final first = Dates.dateOnly(now);
    return [for (var i = 0; i < 7; i++) DateTime(first.year, first.month, first.day + i)];
  }

  List<Booking> othersOn(DateTime d) {
    final from = Dates.dateOnly(d), to = from.add(const Duration(days: 1));
    return others.where((b) => b.overlaps(from, to)).toList();
  }

  List<Booking> get conflicts => others.where((b) => b.overlaps(start, end)).toList();

  // видане бронювання можна лише продовжити, тож початок у минулому — нормально
  bool get startsInPast =>
      editing?.status != BookingStatus.issued && start.isBefore(now.subtract(const Duration(minutes: 1)));
  bool get tooShort => duration < const Duration(minutes: 30);
  bool get tooLong => duration > Duration(days: equipment.maxDays);
  bool get unavailable => equipment.state != EquipmentState.available;

  // що не так з обраним часом; null — все гаразд
  String? get problem {
    if (unavailable) return '${equipment.name}: ${equipment.state.label.toLowerCase()}, бронювання недоступне';
    if (tooShort) return 'Мінімальна тривалість — 30 хв';
    if (startsInPast) return 'Початок уже минув — оберіть пізніший час';
    if (tooLong) return 'Перевищено ліміт ${Dates.days(equipment.maxDays)}';
    final c = conflicts;
    if (c.isNotEmpty) {
      final from = c.first.start.isAfter(start) ? c.first.start : start;
      final to = c.first.end.isBefore(end) ? c.first.end : end;
      return 'Перетин ${Dates.time(from)}–${Dates.time(to)} з іншим бронюванням';
    }
    return null;
  }

  bool get canSubmit => problem == null && status == BookingFormStatus.editing;

  BookingFormState copyWith({
    DateTime? day,
    DateTime? start,
    DateTime? end,
    DateTime? now,
    String? purpose,
    String? note,
    bool? remind,
    List<Booking>? others,
    BookingFormStatus? status,
    String? Function()? error,
    BookingStatus? resultStatus,
  }) => BookingFormState(
    equipment: equipment,
    editing: editing,
    day: day ?? this.day,
    start: start ?? this.start,
    end: end ?? this.end,
    now: now ?? this.now,
    purpose: purpose ?? this.purpose,
    note: note ?? this.note,
    remind: remind ?? this.remind,
    others: others ?? this.others,
    status: status ?? this.status,
    error: error != null ? error() : this.error,
    resultStatus: resultStatus ?? this.resultStatus,
  );

  @override
  List<Object?> get props => [
    equipment,
    editing,
    day,
    start,
    end,
    now,
    purpose,
    note,
    remind,
    others,
    status,
    error,
    resultStatus,
  ];
}
