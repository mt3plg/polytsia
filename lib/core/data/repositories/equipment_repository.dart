import '../models/models.dart';
import 'data_failure.dart';
import 'live_list.dart';

// каталог обладнання. екрани і блоки знають лише інтерфейс: у застосунку — firestore, у тестах — пам’ять
abstract interface class EquipmentRepository {
  // весь каталог, включно зі списаним; оновлюється після кожної зміни
  Stream<List<Equipment>> watchAll();

  // id для нової речі ще до запису, щоб під ним завантажити фото
  String newId();

  // якщо в draft порожній id, його видає сховище
  Future<Equipment> create(Equipment draft);

  Future<void> update(Equipment equipment);

  Future<void> delete(String id);
}

// захардкоджений каталог у пам’яті з невеликою затримкою, як у справжнього сервера
class InMemoryEquipmentRepository implements EquipmentRepository {
  InMemoryEquipmentRepository({Iterable<Equipment> seed = const [], this.latency = Duration.zero})
    : _list = LiveList(seed);

  final LiveList<Equipment> _list;
  final Duration latency;
  var _seq = 0;

  @override
  Stream<List<Equipment>> watchAll() => _list.watch();

  @override
  String newId() => 'eq-${DateTime.now().microsecondsSinceEpoch}-${_seq++}';

  @override
  Future<Equipment> create(Equipment draft) async {
    await _wait();
    _checkCode(draft.code, exceptId: null);
    final created = draft.id.isEmpty ? draft.copyWith(id: newId()) : draft;
    _list.mutate((items) => items.insert(0, created));
    return created;
  }

  @override
  Future<void> update(Equipment equipment) async {
    await _wait();
    final i = _list.items.indexWhere((e) => e.id == equipment.id);
    if (i < 0) throw const DataFailure('Цю позицію вже видалено.');
    _checkCode(equipment.code, exceptId: equipment.id);
    _list.mutate((items) => items[i] = equipment);
  }

  @override
  Future<void> delete(String id) async {
    await _wait();
    _list.mutate((items) => items.removeWhere((e) => e.id == id));
  }

  // інвентарний номер унікальний у межах кафедри
  void _checkCode(String code, {required String? exceptId}) {
    final taken = _list.items.any((e) => e.id != exceptId && e.code.toUpperCase() == code.toUpperCase());
    if (taken) throw DataFailure('Інвентарний номер $code уже використовується.');
  }

  Future<void> _wait() => latency == Duration.zero ? Future.value() : Future.delayed(latency);
}
