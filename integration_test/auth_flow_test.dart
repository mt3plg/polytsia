import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:polytsia/app/app.dart';
import 'package:polytsia/core/services/analytics_service.dart';
import 'package:polytsia/core/services/crash_reporter.dart';
import 'package:polytsia/core/services/firebase_auth_repository.dart';
import 'package:polytsia/firebase_options.dart';

// наскрізний сценарій зі справжнім firebase на симуляторі:
// flutter test integration_test -d <simulator>
// рядки «SHOT:назва» ловить скрипт і знімає екран симулятора

const _email = 'o.kovalenko@example.com';
const _password = 'Polytsia2026';
const _newPassword = 'Polytsia2027!';

Future<void> _back(WidgetTester tester) async {
  tester.state<NavigatorState>(find.byType(Navigator).first).pop();
  await _settle(tester);
}

Future<void> _shot(WidgetTester tester, String name) async {
  await _settle(tester);
  debugPrint('SHOT:$name');
  // даємо скрипту час зробити знімок
  await Future<void>.delayed(const Duration(seconds: 3));
}

// чекаємо на віджет, поки йде мережевий запит (pumpAndSettle завис би на крутилці)
Future<void> _waitFor(WidgetTester tester, Finder finder, {int seconds = 20}) async {
  for (var i = 0; i < seconds * 10; i++) {
    await tester.pump();
    await Future<void>.delayed(const Duration(milliseconds: 100));
    if (finder.evaluate().isNotEmpty) return;
  }
  throw TestFailure('не дочекались $finder');
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.pump();
    await Future<void>.delayed(const Duration(milliseconds: 60));
  }
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  // ListView будує лише видиме, тож спершу докручуємо до елемента
  if (finder.evaluate().isEmpty) {
    await tester.scrollUntilVisible(finder, 250, scrollable: find.byType(Scrollable).hitTestable().first);
  }
  await tester.ensureVisible(finder);
  await _settle(tester);
  await tester.tap(finder);
  await _settle(tester);
}

Future<void> _type(WidgetTester tester, int index, String text) async {
  final field = find.byType(TextFormField).at(index);
  await tester.ensureVisible(field);
  await tester.enterText(field, text);
  await _settle(tester);
  // на симуляторі справжня клавіатура інколи перебиває введення з тесту —
  // тоді ставимо текст прямо в контролер, TextFormField це теж підхоплює
  final editable = tester.widget<EditableText>(find.descendant(of: field, matching: find.byType(EditableText)));
  if (editable.controller.text != text) {
    editable.controller.text = text;
    await _settle(tester);
  }
}

// прибираємо тестовий акаунт з минулого запуску
Future<void> _cleanup() async {
  final auth = FirebaseAuth.instance;
  for (final p in [_password, _newPassword]) {
    try {
      final cred = await auth.signInWithEmailAndPassword(email: _email, password: p);
      await cred.user!.delete();
      return;
    } on FirebaseAuthException {
      continue;
    }
  }
  await auth.signOut();
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('реєстрація, профіль, зміна пароля, вихід і відновлення', (tester) async {
    await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
    await _cleanup();

    await tester.pumpWidget(
      PolytsiaApp(
        authRepository: FirebaseAuthRepository(),
        analytics: AnalyticsService(FirebaseAnalytics.instance),
        crashReporter: CrashReporter(FirebaseCrashlytics.instance),
      ),
    );
    await _settle(tester);

    // реєстрація з помилками
    await _tap(tester, find.text('Зареєструватися'));
    await _type(tester, 0, 'Олександр');
    await _type(tester, 1, 'o.kovalenko@lpnu');
    await _type(tester, 2, '067214');
    await _type(tester, 3, 'polytsia');
    await _type(tester, 4, 'polytsia1');
    await _tap(tester, find.text('Створити акаунт'));
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 1000));
    await _settle(tester);
    await _shot(tester, '03_register_validation');

    // правильні дані + аватарка з набору
    await _type(tester, 0, 'Олександр Коваленко');
    await _type(tester, 1, _email);
    await _type(tester, 2, '+380 67 214 03 31');
    await _type(tester, 3, _password);
    await _type(tester, 4, _password);
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 1000));
    await _settle(tester);
    await _tap(tester, find.text('Фото профілю'));
    await Future<void>.delayed(const Duration(seconds: 3));
    await _settle(tester);
    await _shot(tester, '04_photo_picker');
    await _tap(tester, find.descendant(of: find.byType(GridView), matching: find.byType(GestureDetector)).at(1));
    await Future<void>.delayed(const Duration(seconds: 2));
    await _settle(tester);
    await _shot(tester, '05_register_filled');

    await _tap(tester, find.text('Створити акаунт'));
    await _waitFor(tester, find.text('Акаунт створено'));
    await _shot(tester, '06_register_done');
    await _tap(tester, find.text('Добре'));
    await _waitFor(tester, find.text('Привіт, Олександр'));
    await Future<void>.delayed(const Duration(seconds: 2));
    await _settle(tester);
    await _shot(tester, '07_home');

    // профіль
    await _tap(tester, find.text('Профіль').last);
    await Future<void>.delayed(const Duration(seconds: 2));
    await _settle(tester);
    await _shot(tester, '08_profile');

    // редагування: ім’я + своє посилання на фото
    await _tap(tester, find.text('Олександр Коваленко'));
    await _type(tester, 0, '');
    await tester.tap(find.text('Зберегти'));
    await _settle(tester);
    await _shot(tester, '09_edit_validation');
    await _type(tester, 0, 'Олександр Коваль');
    // знімаємо фокус, щоб поле перевірилось ще раз і стара помилка зникла
    FocusManager.instance.primaryFocus?.unfocus();
    await _settle(tester);
    await _tap(tester, find.text('Змінити фото'));
    await _tap(tester, find.text('Своє посилання'));
    await tester.enterText(find.byType(TextFormField).last, 'http://example.com/me.png');
    await _tap(tester, find.text('Переглянути'));
    await _shot(tester, '10_photo_url_error');
    await tester.enterText(
      find.byType(TextFormField).last,
      'https://api.dicebear.com/9.x/lorelei/png?seed=Kovalenko&backgroundColor=d9e3ef&size=256',
    );
    await _tap(tester, find.text('Переглянути'));
    await Future<void>.delayed(const Duration(seconds: 3));
    await _settle(tester);
    await _shot(tester, '11_photo_url_preview');
    await _tap(tester, find.text('Використати'));
    // текст поставили напряму в контролер, тож перевіряємо форму ще раз
    tester.state<FormState>(find.byType(Form)).validate();
    FocusManager.instance.primaryFocus?.unfocus();
    await Future<void>.delayed(const Duration(seconds: 2));
    await _settle(tester);
    await _shot(tester, '12_edit_profile');
    await _tap(tester, find.text('Зберегти'));
    await _waitFor(tester, find.text('Дані збережено'));
    await _tap(tester, find.text('Добре'));
    await tester.drag(find.byType(Scrollable).hitTestable().first, const Offset(0, 800));
    await Future<void>.delayed(const Duration(seconds: 2));
    await _settle(tester);
    await _shot(tester, '13_profile_updated');

    // зміна пароля: спершу неправильний поточний
    await _tap(tester, find.text('Олександр Коваль'));
    await _tap(tester, find.text('Змінити пароль'));
    await _type(tester, 0, 'Wrongpass1');
    await _type(tester, 1, _newPassword);
    await _type(tester, 2, _newPassword);
    await _tap(tester, find.text('Зберегти пароль'));
    await _waitFor(tester, find.text('Поточний пароль неправильний.'));
    await _shot(tester, '14_change_password_error');
    await _type(tester, 0, _password);
    await _tap(tester, find.text('Зберегти пароль'));
    await _waitFor(tester, find.text('Пароль змінено'));
    await _shot(tester, '15_password_changed');
    await _tap(tester, find.text('Добре'));
    await _back(tester);

    // тестова помилка для crashlytics
    await _tap(tester, find.text('Надіслати тестову помилку'));
    await _waitFor(tester, find.text('Помилку записано'));
    await _shot(tester, '16_test_error');
    await _tap(tester, find.text('Добре'));

    // вихід → екран входу
    await _tap(tester, find.text('Вийти'));
    await _waitFor(tester, find.text('Спільне обладнання'));

    // відновлення пароля
    await _type(tester, 0, _email);
    await _tap(tester, find.text('Забули пароль?'));
    await _tap(tester, find.text('Надіслати посилання'));
    await _waitFor(tester, find.text('Лист надіслано'));
    await _shot(tester, '17_forgot_sent');
    await _back(tester);

    // вхід новим паролем
    await _type(tester, 0, _email);
    await _type(tester, 1, _newPassword);
    await _tap(tester, find.text('Увійти'));
    await _waitFor(tester, find.text('Привіт, Олександр'));
    expect(FirebaseAuth.instance.currentUser?.displayName, 'Олександр Коваль');
  });
}
