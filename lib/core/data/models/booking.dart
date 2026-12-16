import 'package:equatable/equatable.dart';

enum BookingStatus {
  pending('Очікує'),
  confirmed('Підтверджено'),
  issued('Видано'),
  completed('Завершено'),
  cancelled('Скасовано'),
  rejected('Відхилено');

  const BookingStatus(this.label);

  final String label;

  // такі бронювання тримають час за собою
  bool get isOpen => this == pending || this == confirmed || this == issued;
}

// вкладки на екрані «Бронювання»
enum BookingSegment {
  active('Активні'),
  upcoming('Майбутні'),
  history('Історія');

  const BookingSegment(this.label);

  final String label;
}

// мета з макета: навчання, курсова, захід, інше
abstract final class BookingPurpose {
  static const all = ['Навчання', 'Курсова', 'Захід', 'Інше'];
}

class Booking extends Equatable {
  const Booking({
    required this.id,
    required this.equipmentId,
    required this.userId,
    required this.userName,
    required this.start,
    required this.end,
    required this.createdAt,
    this.userGroup = '',
    this.purpose = 'Навчання',
    this.note = '',
    this.remind = true,
    this.status = BookingStatus.pending,
    this.rejectReason,
    this.issuedAt,
    this.returnedAt,
  });

  final String id;
  final String equipmentId;
  final String userId;
  final String userName;
  final String userGroup;
  final DateTime start;
  final DateTime end;
  final String purpose;

  // пояснення від користувача, лаборант бачить його в заявці
  final String note;
  final bool remind;
  final BookingStatus status;
  final String? rejectReason;
  final DateTime createdAt;

  // фактичні видача і повернення, їх фіксує лаборант
  final DateTime? issuedAt;
  final DateTime? returnedAt;

  Duration get duration => end.difference(start);

  bool overlaps(DateTime from, DateTime to) => start.isBefore(to) && from.isBefore(end);

  // видано, а час уже минув
  bool isOverdue(DateTime now) => status == BookingStatus.issued && end.isBefore(now);

  BookingSegment segment(DateTime now) {
    if (!status.isOpen) return BookingSegment.history;
    if (status == BookingStatus.issued) return BookingSegment.active;
    if (!end.isAfter(now)) return BookingSegment.history;
    if (!start.isAfter(now)) return BookingSegment.active;
    return BookingSegment.upcoming;
  }

  Booking copyWith({
    DateTime? start,
    DateTime? end,
    String? purpose,
    String? note,
    bool? remind,
    BookingStatus? status,
    String? Function()? rejectReason,
    DateTime? Function()? issuedAt,
    DateTime? Function()? returnedAt,
  }) => Booking(
    id: id,
    equipmentId: equipmentId,
    userId: userId,
    userName: userName,
    userGroup: userGroup,
    start: start ?? this.start,
    end: end ?? this.end,
    purpose: purpose ?? this.purpose,
    note: note ?? this.note,
    remind: remind ?? this.remind,
    status: status ?? this.status,
    rejectReason: rejectReason != null ? rejectReason() : this.rejectReason,
    createdAt: createdAt,
    issuedAt: issuedAt != null ? issuedAt() : this.issuedAt,
    returnedAt: returnedAt != null ? returnedAt() : this.returnedAt,
  );

  @override
  List<Object?> get props => [
    id,
    equipmentId,
    userId,
    userName,
    userGroup,
    start,
    end,
    purpose,
    note,
    remind,
    status,
    rejectReason,
    createdAt,
    issuedAt,
    returnedAt,
  ];
}
