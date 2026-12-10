part of 'requests_bloc.dart';

enum RequestsStatus { initial, loading, ready }

class RequestsNotice extends Equatable {
  const RequestsNotice(this.text, {this.error = false, this.seq = 0});

  final String text;
  final bool error;
  final int seq;

  @override
  List<Object?> get props => [text, error, seq];
}

class RequestsState extends Equatable {
  const RequestsState({
    required this.now,
    this.status = RequestsStatus.initial,
    this.all = const [],
    this.equipment = const {},
    this.busy = const {},
    this.notice,
  });

  final RequestsStatus status;
  final List<Booking> all;
  final Map<String, Equipment> equipment;
  final DateTime now;

  // заявки, над якими зараз іде дія
  final Set<String> busy;
  final RequestsNotice? notice;

  int get nextSeq => (notice?.seq ?? 0) + 1;

  Booking? byId(String id) => all.where((b) => b.id == id).firstOrNull;

  Equipment? equipmentOf(Booking b) => equipment[b.equipmentId];

  String equipmentName(Booking b) => equipment[b.equipmentId]?.name ?? 'Обладнання';

  // нові — від свіжих до старих; прострочені заявки вже нецікаві
  List<Booking> get pending =>
      all.where((b) => b.status == BookingStatus.pending && b.end.isAfter(now)).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  List<Booking> get confirmed =>
      all.where((b) => b.status == BookingStatus.confirmed && b.end.isAfter(now)).toList()
        ..sort((a, b) => a.start.compareTo(b.start));

  List<Booking> get issued =>
      all.where((b) => b.status == BookingStatus.issued).toList()..sort((a, b) => a.end.compareTo(b.end));

  // з чим перетинається заявка: інші відкриті бронювання тієї ж речі
  List<Booking> conflictsOf(Booking b) =>
      all
          .where((o) => o.id != b.id && o.equipmentId == b.equipmentId && o.status.isOpen && o.overlaps(b.start, b.end))
          .toList()
        ..sort((x, y) => x.start.compareTo(y.start));

  // усі бронювання тієї ж речі в той самий день — для шкали
  List<Booking> sameDay(Booking b) => all
      .where(
        (o) => o.id != b.id && o.equipmentId == b.equipmentId && o.status.isOpen && Dates.sameDay(o.start, b.start),
      )
      .toList();

  RequestsState copyWith({
    RequestsStatus? status,
    List<Booking>? all,
    Map<String, Equipment>? equipment,
    DateTime? now,
    Set<String>? busy,
    RequestsNotice? notice,
  }) => RequestsState(
    status: status ?? this.status,
    all: all ?? this.all,
    equipment: equipment ?? this.equipment,
    now: now ?? this.now,
    busy: busy ?? this.busy,
    notice: notice ?? this.notice,
  );

  @override
  List<Object?> get props => [status, all, equipment, now, busy, notice];
}
