import 'package:cloud_firestore/cloud_firestore.dart';

import '../../models/models.dart';
import '../booking_repository.dart';
import '../data_failure.dart';
import 'firestore_mappers.dart';

// бронювання у колекції bookings.
// перевірка перетину і запис ідуть в одній транзакції: вона читає й оновлює лічильник bookingRev
// документа обладнання, тому дві одночасні заявки на ту саму річ не пройдуть обидві —
// друга транзакція перезапуститься і вже побачить першу
class FirestoreBookingRepository implements BookingRepository {
  FirestoreBookingRepository(this._db)
    : _col = _db.collection(Collections.bookings),
      _equipment = _db.collection(Collections.equipment);

  final FirebaseFirestore _db;
  final CollectionReference<Json> _col;
  final CollectionReference<Json> _equipment;

  static final _open = [
    for (final s in BookingStatus.values)
      if (s.isOpen) s.name,
  ];

  @override
  Stream<List<Booking>> watchAll() =>
      FirestoreMappers.watch(_col.snapshots().map((s) => s.docs.map(FirestoreMappers.booking).toList()));

  @override
  Future<Booking> create(Booking draft) => FirestoreMappers.guard(() async {
    _checkTimes(draft);
    final ref = _col.doc();
    await _db.runTransaction((tx) async {
      await _lock(tx, draft.equipmentId);
      await _ensureFree(draft.equipmentId, draft.start, draft.end, exceptId: null);
      tx.set(ref, {
        ...FirestoreMappers.bookingToMap(draft),
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
    return Booking(
      id: ref.id,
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
  });

  // власник змінює лише час, мету, коментар, нагадування і статус — так і в правилах доступу
  @override
  Future<void> update(Booking booking) => FirestoreMappers.guard(() async {
    _checkTimes(booking);
    final ref = _col.doc(booking.id);
    await _db.runTransaction((tx) async {
      if (!(await tx.get(ref)).exists) throw const DataFailure('Бронювання не знайдено.');
      await _lock(tx, booking.equipmentId);
      await _ensureFree(booking.equipmentId, booking.start, booking.end, exceptId: booking.id);
      tx.update(ref, {
        'start': Timestamp.fromDate(booking.start),
        'end': Timestamp.fromDate(booking.end),
        'purpose': booking.purpose,
        'note': booking.note,
        'remind': booking.remind,
        'status': booking.status.name,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  });

  // рішення лаборанта, видача, повернення або скасування власником
  @override
  Future<void> setStatus(String id, BookingStatus status, {String? reason}) => FirestoreMappers.guard(() async {
    final ref = _col.doc(id);
    await _db.runTransaction((tx) async {
      final snap = await tx.get(ref);
      if (!snap.exists) throw const DataFailure('Бронювання не знайдено.');
      final current = FirestoreMappers.booking(snap);
      if (status == BookingStatus.confirmed && current.status == BookingStatus.pending) {
        await _lock(tx, current.equipmentId);
        // підтвердити можна, лише якщо час досі вільний від підтверджених і виданих
        final others = await _openFor(current.equipmentId);
        final clash = others.any(
          (b) =>
              b.id != id &&
              (b.status == BookingStatus.confirmed || b.status == BookingStatus.issued) &&
              b.overlaps(current.start, current.end),
        );
        if (clash) throw const DataFailure('На цей час уже є підтверджене бронювання.');
      }
      tx.update(ref, {
        'status': status.name,
        if (reason != null || status == BookingStatus.rejected) 'rejectReason': reason,
        // фактичні дати видачі й повернення зі специфікації
        if (status == BookingStatus.issued) 'issuedAt': FieldValue.serverTimestamp(),
        if (status == BookingStatus.completed) 'returnedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  });

  // у хмарі демо-бронювання не створюються: стартові дані один раз заливає seed-тест
  @override
  Future<void> seedDemo(AppUser user, {String group = ''}) async {}

  // читаємо й збільшуємо лічильник у документі речі: так транзакції на одну річ ідуть по черзі
  Future<void> _lock(Transaction tx, String equipmentId) async {
    final ref = _equipment.doc(equipmentId);
    final snap = await tx.get(ref);
    if (!snap.exists) throw const DataFailure('Цієї речі вже немає в каталозі.');
    tx.update(ref, {'bookingRev': FieldValue.increment(1)});
  }

  Future<void> _ensureFree(String equipmentId, DateTime start, DateTime end, {required String? exceptId}) async {
    final clash = (await _openFor(equipmentId)).any((b) => b.id != exceptId && b.overlaps(start, end));
    if (clash) throw const BookingConflict();
  }

  // відкриті бронювання речі, завжди з сервера, не з кешу
  Future<List<Booking>> _openFor(String equipmentId) async {
    final snap = await _col
        .where('equipmentId', isEqualTo: equipmentId)
        .where('status', whereIn: _open)
        .get(const GetOptions(source: Source.server));
    return snap.docs.map(FirestoreMappers.booking).toList();
  }

  static void _checkTimes(Booking b) {
    if (!b.end.isAfter(b.start)) throw const DataFailure('Кінець має бути пізніше за початок.');
  }
}
