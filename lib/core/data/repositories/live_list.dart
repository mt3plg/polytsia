import 'dart:async';

// список у пам’яті, на який можна підписатись: новий слухач одразу отримує поточний стан,
// далі — кожну зміну. так само поводитимуться знімки firestore, тож блоки не доведеться переписувати
class LiveList<T> {
  LiveList([Iterable<T> initial = const []]) : _items = List.of(initial);

  final List<T> _items;
  final _changes = StreamController<List<T>>.broadcast(sync: true);

  List<T> get items => List.unmodifiable(_items);

  Stream<List<T>> watch() {
    StreamSubscription<List<T>>? sub;
    late final StreamController<List<T>> out;
    out = StreamController<List<T>>(
      onListen: () {
        out.add(items);
        sub = _changes.stream.listen(out.add);
      },
      // не повертаємо future від cancel: тоді .first завершується одразу, без очікування відписки
      onCancel: () {
        sub?.cancel();
      },
    );
    return out.stream;
  }

  void mutate(void Function(List<T> items) change) {
    change(_items);
    _changes.add(items);
  }

  Future<void> dispose() => _changes.close();
}
