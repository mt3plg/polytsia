// помилка роботи з даними з текстом для людини
class DataFailure implements Exception {
  const DataFailure(this.message);

  final String message;

  @override
  String toString() => 'DataFailure: $message';
}

// обраний час перетинається з іншим бронюванням
class BookingConflict extends DataFailure {
  const BookingConflict() : super('Цей час уже зайнятий. Оберіть інший інтервал.');
}
