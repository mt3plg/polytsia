import 'package:cloud_firestore/cloud_firestore.dart';

import '../../models/models.dart';
import '../notification_repository.dart';
import 'firestore_mappers.dart';

// історія сповіщень у колекції notifications; кожен бачить лише свої
class FirestoreNotificationRepository implements NotificationRepository {
  FirestoreNotificationRepository(FirebaseFirestore db) : _col = db.collection(Collections.notifications);

  final CollectionReference<Json> _col;

  // сортуємо на пристрої, тож складений індекс (userId + createdAt) не потрібен
  @override
  Stream<List<AppNotification>> watchFor(String uid) => FirestoreMappers.watch(
    _col
        .where('userId', isEqualTo: uid)
        .snapshots()
        .map(
          (s) => s.docs.map(FirestoreMappers.notification).toList()..sort((a, b) => b.createdAt.compareTo(a.createdAt)),
        ),
  );

  @override
  Future<void> add(AppNotification notification) => FirestoreMappers.guard(() async {
    final ref = notification.id.isEmpty ? _col.doc() : _col.doc(notification.id);
    await ref.set(FirestoreMappers.notificationToMap(notification));
  });

  @override
  Future<void> markRead(String id) => FirestoreMappers.guard(() => _col.doc(id).update({'read': true}));

  // усі непрочитані одним пакетом записів
  @override
  Future<void> markAllRead(String uid) => FirestoreMappers.guard(() async {
    final unread = await _col.where('userId', isEqualTo: uid).where('read', isEqualTo: false).get();
    if (unread.docs.isEmpty) return;
    final batch = _col.firestore.batch();
    for (final d in unread.docs) {
      batch.update(d.reference, {'read': true});
    }
    await batch.commit();
  });

  // у хмарі сповіщення створюються подіями (рішення лаборанта), а не демо-набором
  @override
  Future<void> seedDemo(AppUser user) async {}
}
