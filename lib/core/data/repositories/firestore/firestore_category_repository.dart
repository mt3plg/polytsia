import 'package:cloud_firestore/cloud_firestore.dart';

import '../../models/models.dart';
import '../category_repository.dart';
import 'firestore_mappers.dart';

// категорії у колекції categories
class FirestoreCategoryRepository implements CategoryRepository {
  FirestoreCategoryRepository(FirebaseFirestore db) : _col = db.collection(Collections.categories);

  final CollectionReference<Json> _col;

  @override
  Stream<List<Category>> watchAll() => FirestoreMappers.watch(
    _col.orderBy('order').snapshots().map((s) => s.docs.map(FirestoreMappers.category).toList()),
  );

  @override
  Future<Category> create({required String name, required String icon}) => FirestoreMappers.guard(() async {
    final last = await _col.orderBy('order', descending: true).limit(1).get();
    final order = last.docs.isEmpty ? 1 : FirestoreMappers.category(last.docs.first).order + 1;
    final ref = _col.doc();
    final created = Category(id: ref.id, name: name.trim(), icon: icon, order: order);
    await ref.set(FirestoreMappers.categoryToMap(created));
    return created;
  });
}
