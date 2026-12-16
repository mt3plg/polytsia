import '../models/models.dart';
import 'live_list.dart';

// категорії обладнання (колекція categories)
abstract interface class CategoryRepository {
  // усі категорії за порядком відображення
  Stream<List<Category>> watchAll();

  // нова категорія стає останньою в списку
  Future<Category> create({required String name, required String icon});
}

class InMemoryCategoryRepository implements CategoryRepository {
  InMemoryCategoryRepository({Iterable<Category> seed = const []}) : _list = LiveList(seed);

  final LiveList<Category> _list;

  @override
  Stream<List<Category>> watchAll() => _list.watch().map((all) => [...all]..sort((a, b) => a.order.compareTo(b.order)));

  @override
  Future<Category> create({required String name, required String icon}) async {
    final order = _list.items.fold(0, (max, c) => c.order > max ? c.order : max) + 1;
    final created = Category(id: 'cat-$order', name: name.trim(), icon: icon, order: order);
    _list.mutate((items) => items.add(created));
    return created;
  }
}
