import '../models/models.dart';
import 'data_failure.dart';
import 'live_list.dart';

abstract interface class BookingRepository {
  // усі бронювання: свої показуємо в списку, чужі — як зайнятий час
  Stream<List<Booking>> watchAll();

  // перевірка перетину і запис відбуваються разом, як у транзакції
  Future<Booking> create(Booking draft);

  // зміна часу, мети чи нагадування; знову перевіряє перетини
  Future<void> update(Booking booking);

  Future<void> setStatus(String id, BookingStatus status, {String? reason});

  // демо-бронювання для нового користувача, поки немає справжньої бази
  Future<void> seedDemo(AppUser user, {String group});
}

class InMemoryBookingRepository implements BookingRepository {
  InMemoryBookingRepository({Iterable<Booking> seed = const [], this.demoFor, this.latency = Duration.zero})
    : _list = LiveList(seed);

  final LiveList<Booking> _list;
  final Duration latency;

  // будує демо-бронювання конкретного користувача
  final List<Booking> Function(AppUser user, String group)? demoFor;
  final _seeded = <String>{};
  var _seq = 0;

  List<Booking> get snapshot => _list.items;

  @override
  Stream<List<Booking>> watchAll() => _list.watch();

  @override
  Future<Booking> create(Booking draft) async {
    await _wait();
    _checkFree(draft);
    final created = Booking(
      id: 'bk-${DateTime.now().microsecondsSinceEpoch}-${_seq++}',
      equipmentId: draft.equipmentId,
      userId: draft.userId,
      userName: draft.userName,
      userGroup: draft.userGroup,
      start: draft.start,
      end: draft.end,
      purpose: draft.purpose,
      note: draft.note,
      remind: draft.remind,
      status: draft.status,
      createdAt: draft.createdAt,
    );
    _list.mutate((items) => items.add(created));
    return created;
  }

  @override
  Future<void> update(Booking booking) async {
    await _wait();
    final i = _indexOf(booking.id);
    _checkFree(booking);
    _list.mutate((items) => items[i] = booking);
  }

  @override
  Future<void> setStatus(String id, BookingStatus status, {String? reason}) async {
    await _wait();
    final i = _indexOf(id);
    final current = _list.items[i];
    // підтвердити можна лише якщо час досі вільний від підтверджених і виданих
    if (status == BookingStatus.confirmed && current.status == BookingStatus.pending) {
      final clash = _list.items.any(
        (b) =>
            b.id != id &&
            b.equipmentId == current.equipmentId &&
            (b.status == BookingStatus.confirmed || b.status == BookingStatus.issued) &&
            b.overlaps(current.start, current.end),
      );
      if (clash) throw const DataFailure('На цей час уже є підтверджене бронювання.');
    }
    _list.mutate((items) => items[i] = current.copyWith(status: status, rejectReason: () => reason));
  }

  @override
  Future<void> seedDemo(AppUser user, {String group = ''}) async {
    if (demoFor == null || !_seeded.add(user.uid)) return;
    if (_list.items.any((b) => b.userId == user.uid)) return;
    final demo = demoFor!(user, group);
    _list.mutate((items) => items.addAll(demo));
  }

  int _indexOf(String id) {
    final i = _list.items.indexWhere((b) => b.id == id);
    if (i < 0) throw const DataFailure('Бронювання не знайдено.');
    return i;
  }

  void _checkFree(Booking b) {
    if (!b.end.isAfter(b.start)) throw const DataFailure('Кінець має бути пізніше за початок.');
    final clash = _list.items.any(
      (o) => o.id != b.id && o.equipmentId == b.equipmentId && o.status.isOpen && o.overlaps(b.start, b.end),
    );
    if (clash) throw const BookingConflict();
  }

  Future<void> _wait() => latency == Duration.zero ? Future.value() : Future.delayed(latency);
}
