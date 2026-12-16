import 'package:cloud_firestore/cloud_firestore.dart';

import '../../models/models.dart';
import '../data_failure.dart';
import '../equipment_repository.dart';
import 'firestore_mappers.dart';

// каталог у колекції equipment
class FirestoreEquipmentRepository implements EquipmentRepository {
  FirestoreEquipmentRepository(FirebaseFirestore db) : _col = db.collection(Collections.equipment);

  final CollectionReference<Json> _col;

  @override
  Stream<List<Equipment>> watchAll() =>
      FirestoreMappers.watch(_col.snapshots().map((s) => s.docs.map(FirestoreMappers.equipment).toList()));

  // id видає firestore ще до запису: під ним завантажуються фото
  @override
  String newId() => _col.doc().id;

  @override
  Future<Equipment> create(Equipment draft) => FirestoreMappers.guard(() async {
    await _checkCode(draft.code, exceptId: null);
    final ref = draft.id.isEmpty ? _col.doc() : _col.doc(draft.id);
    await ref.set({
      ...FirestoreMappers.equipmentToMap(draft),
      'bookingRev': 0,
      'createdAt': FieldValue.serverTimestamp(),
    });
    return draft.copyWith(id: ref.id);
  });

  @override
  Future<void> update(Equipment equipment) => FirestoreMappers.guard(() async {
    await _checkCode(equipment.code, exceptId: equipment.id);
    final ref = _col.doc(equipment.id);
    if (!(await ref.get()).exists) throw const DataFailure('Цю позицію вже видалено.');
    await ref.update(FirestoreMappers.equipmentToMap(equipment));
  });

  @override
  Future<void> delete(String id) => FirestoreMappers.guard(() => _col.doc(id).delete());

  // інвентарний номер унікальний у межах кафедри
  Future<void> _checkCode(String code, {required String? exceptId}) async {
    final same = await _col.where('codeKey', isEqualTo: code.toUpperCase()).limit(2).get();
    if (same.docs.any((d) => d.id != exceptId)) {
      throw DataFailure('Інвентарний номер $code уже використовується.');
    }
  }
}
