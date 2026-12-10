part of 'bookings_bloc.dart';

enum BookingsStatus { initial, loading, ready, failure }

// разове повідомлення для SnackBar; seq робить кожне повідомлення новим, навіть з тим самим текстом
class BookingsNotice extends Equatable {
  const BookingsNotice(this.text, {this.error = false, this.seq = 0});

  final String text;
  final bool error;
  final int seq;

  @override
  List<Object?> get props => [text, error, seq];
}

class BookingsState extends Equatable {
  const BookingsState({
    required this.now,
    this.status = BookingsStatus.initial,
    this.userId,
    this.all = const [],
    this.equipment = const {},
    this.notice,
  });

  final BookingsStatus status;
  final String? userId;

  // усі бронювання системи: свої для списків, чужі — для перевірки зайнятості
  final List<Booking> all;
  final Map<String, Equipment> equipment;
  final DateTime now;
  final BookingsNotice? notice;

  List<Booking> get mine => all.where((b) => b.userId == userId).toList();

  Booking? byId(String id) => all.where((b) => b.id == id).firstOrNull;

  // річ могли видалити з каталогу, а історія лишилась
  Equipment equipmentOf(Booking b) =>
      equipment[b.equipmentId] ??
      Equipment(
        id: b.equipmentId,
        name: 'Видалена позиція',
        category: 'Обладнання',
        code: '—',
        illustration: 'camera',
        background: const Color(0xFFE4E1DA),
        room: '—',
      );

  List<Booking> segment(BookingSegment s) {
    final list = mine.where((b) => b.segment(now) == s).toList();
    // історію — від нових до старих, решту — за часом початку
    list.sort((a, b) => s == BookingSegment.history ? b.start.compareTo(a.start) : a.start.compareTo(b.start));
    return list;
  }

  // що зараз на руках (для картки на головній)
  Booking? get current {
    final active = segment(BookingSegment.active);
    return active.where((b) => b.status == BookingStatus.issued).firstOrNull ?? active.firstOrNull;
  }

  // найближчі 7 днів, без поточного
  List<Booking> get thisWeek {
    final limit = Dates.dateOnly(now).add(const Duration(days: 8));
    return segment(BookingSegment.upcoming).where((b) => b.start.isBefore(limit)).toList();
  }

  int get activeCount => segment(BookingSegment.active).length;
  int get upcomingCount => segment(BookingSegment.upcoming).length;
  int get completedCount => mine.where((b) => b.status == BookingStatus.completed).length;
  int get overdueCount => mine.where((b) => b.isOverdue(now)).length;

  BookingsState withNotice(String text, {bool error = false}) => copyWith(
    notice: BookingsNotice(text, error: error, seq: (notice?.seq ?? 0) + 1),
  );

  BookingsState copyWith({
    BookingsStatus? status,
    List<Booking>? all,
    Map<String, Equipment>? equipment,
    DateTime? now,
    BookingsNotice? notice,
  }) => BookingsState(
    status: status ?? this.status,
    userId: userId,
    all: all ?? this.all,
    equipment: equipment ?? this.equipment,
    now: now ?? this.now,
    notice: notice ?? this.notice,
  );

  @override
  List<Object?> get props => [status, userId, all, equipment, now, notice];
}
