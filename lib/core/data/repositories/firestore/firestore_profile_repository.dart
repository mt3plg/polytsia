import 'package:cloud_firestore/cloud_firestore.dart';

import '../../models/models.dart';
import '../profile_repository.dart';
import 'firestore_mappers.dart';

// профіль у документі users/{uid}
class FirestoreProfileRepository implements ProfileRepository {
  FirestoreProfileRepository(FirebaseFirestore db) : _col = db.collection(Collections.users);

  final CollectionReference<Json> _col;

  @override
  Stream<UserProfile> watch(String uid) =>
      FirestoreMappers.watch(_col.doc(uid).snapshots().map(FirestoreMappers.profile));

  @override
  Future<UserProfile> load(String uid) =>
      FirestoreMappers.guard(() async => FirestoreMappers.profile(await _col.doc(uid).get()));

  // merge: поля, яких немає в моделі, не затираються; дата реєстрації ставиться один раз
  @override
  Future<void> save(String uid, UserProfile profile) => FirestoreMappers.guard(
    () => _col.doc(uid).set({
      ...profile.toMap(),
      if (profile.createdAt == null) 'createdAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true)),
  );

  // разом з видаленням акаунта
  @override
  Future<void> delete(String uid) => FirestoreMappers.guard(() => _col.doc(uid).delete());
}
