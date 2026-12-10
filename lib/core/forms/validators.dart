import '../../features/auth/password_rules.dart';

// валідатори для TextFormField: null = все ок, рядок = текст помилки
abstract final class Validators {
  static final _email = RegExp(r'^[\w.+\-]+@[\w\-]+(\.[\w\-]+)*\.[a-zA-Z]{2,}$');
  static final _name = RegExp(r"^[A-Za-zА-Яа-яІіЇїЄєҐґ'’\- ]+$");
  static final _phone = RegExp(r'^\+380\d{9}$');
  static final _https = RegExp(r'^https://[^\s/$.?#].[^\s]*$', caseSensitive: false);

  static String? fullName(String? v) {
    final value = v?.trim() ?? '';
    if (value.isEmpty) return 'Вкажіть ім’я та прізвище';
    if (!_name.hasMatch(value)) return 'Лише літери, пробіл, апостроф і дефіс';
    if (value.split(RegExp(r'\s+')).length < 2) return 'Потрібні і ім’я, і прізвище';
    if (value.length > 60) return 'Задовге ім’я';
    return null;
  }

  static String? email(String? v) {
    final value = v?.trim() ?? '';
    if (value.isEmpty) return 'Вкажіть пошту';
    if (!_email.hasMatch(value)) return 'Неправильний формат, приклад: name@lpnu.ua';
    return null;
  }

  // телефон не обов’язковий, але якщо є, то український
  static String? phone(String? v) {
    final value = (v ?? '').replaceAll(RegExp(r'[\s\-()]'), '');
    if (value.isEmpty) return null;
    if (!_phone.hasMatch(value)) return 'Формат: +380 XX XXX XX XX';
    return null;
  }

  // група або підрозділ: не обов’язково, але без дивних символів — ПЗ-33, кафедра ПЗ
  static String? group(String? v) {
    final value = v?.trim() ?? '';
    if (value.isEmpty) return null;
    if (value.length > 24) return 'Не більше 24 символів';
    if (!RegExp(r"^[A-Za-zА-Яа-яІіЇїЄєҐґ0-9'’\- ]+$").hasMatch(value)) return 'Лише літери, цифри, пробіл і дефіс';
    return null;
  }

  // на вході лише перевірка що щось введено, решту скаже firebase
  static String? loginPassword(String? v) => (v == null || v.isEmpty) ? 'Введіть пароль' : null;

  static String? newPassword(String? v) {
    final p = v ?? '';
    if (p.isEmpty) return 'Введіть пароль';
    if (!PasswordRules.longEnough(p)) return 'Щонайменше 8 символів';
    if (!PasswordRules.mixedCase(p)) return 'Додайте великі й малі літери';
    if (!PasswordRules.digitOrSymbol(p)) return 'Додайте цифру або спецсимвол';
    return null;
  }

  static String? Function(String?) repeat(String Function() original) =>
      (v) => (v ?? '').isEmpty ? 'Повторіть пароль' : (v != original() ? 'Паролі не збігаються' : null);

  static String? httpsUrl(String? v) {
    final value = v?.trim() ?? '';
    if (value.isEmpty) return 'Вставте посилання';
    if (!_https.hasMatch(value)) return 'Посилання має починатися з https://';
    return null;
  }
}
