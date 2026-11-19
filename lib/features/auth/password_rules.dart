/// Правила надійності пароля для підказок в інтерфейсі (без звернення до сервера).
abstract final class PasswordRules {
  static bool longEnough(String p) => p.length >= 8;
  static bool mixedCase(String p) => p.contains(RegExp('[a-zа-яіїєґ]')) && p.contains(RegExp('[A-ZА-ЯІЇЄҐ]'));
  static bool digitOrSymbol(String p) => p.contains(RegExp(r'[0-9!@#$%^&*()_\-+=.,;:?]'));

  /// Від 0 до 4 сегментів.
  static int strength(String p) {
    if (p.isEmpty) return 0;
    return 1 + [longEnough(p), mixedCase(p), digitOrSymbol(p)].where((ok) => ok).length;
  }

  static String label(int strength) => switch (strength) {
        <= 1 => 'Слабкий пароль',
        2 => 'Середній',
        3 => 'Надійний',
        _ => 'Дуже надійний',
      };
}
