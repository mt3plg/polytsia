// що кодують мітки, які сканує застосунок:
// qr на пропуску бронювання і штрихкод інвентарної бірки (у ньому просто інвентарний номер)
abstract final class ScanCodes {
  static const _bookingPrefix = 'polytsia:booking:';

  static String booking(String id) => '$_bookingPrefix$id';

  // id бронювання з qr або null, якщо це інший код
  static String? bookingId(String raw) {
    final value = raw.trim();
    if (!value.startsWith(_bookingPrefix)) return null;
    final id = value.substring(_bookingPrefix.length);
    return id.isEmpty ? null : id;
  }

  // короткий код під qr для звірки вручну: BK-3F9K2A
  static String bookingShort(String id) {
    final h = id.hashCode.abs().toRadixString(36).toUpperCase().padLeft(6, '0');
    return 'BK-${h.substring(h.length - 6)}';
  }

  // інвентарний номер у тому вигляді, як він записаний в equipment.code: ФТ-0142
  static String inventory(String raw) => raw.trim().toUpperCase().replaceAll(' ', '');
}
