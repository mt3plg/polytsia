import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:polytsia/app/app.dart';
import 'package:polytsia/app/dependencies.dart';
import 'package:polytsia/core/services/analytics_service.dart';
import 'package:polytsia/core/services/crash_reporter.dart';
import 'package:polytsia/core/data/repositories/firebase_auth_repository.dart';
import 'package:polytsia/firebase_options.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support.dart';

// наскрізний сценарій зі справжнім firebase на симуляторі:
// flutter test integration_test -d <simulator>

const _email = 'o.kovalenko@example.com';
const _password = 'Polytsia2026';
const _newPassword = 'Polytsia2027!';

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

    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    await tester.pumpWidget(
      PolytsiaApp(
        deps: AppDependencies.demo(
          auth: FirebaseAuthRepository(),
          prefs: prefs,
          analytics: AnalyticsService(FirebaseAnalytics.instance),
          crashReporter: CrashReporter(FirebaseCrashlytics.instance),
        ),
      ),
    );
    await settle(tester);

    // реєстрація з помилками
    await tap(tester, find.text('Зареєструватися'));
    await type(tester, 0, 'Олександр');
    await type(tester, 1, 'o.kovalenko@lpnu');
    await type(tester, 2, '067214');
    await type(tester, 3, 'polytsia');
    await type(tester, 4, 'polytsia1');
    await tap(tester, find.text('Створити акаунт'));
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 1000));
    await settle(tester);
    await shot(tester, '03_register_validation');

    // правильні дані + аватарка з набору
    await type(tester, 0, 'Олександр Коваленко');
    await type(tester, 1, _email);
    await type(tester, 2, '+380 67 214 03 31');
    await type(tester, 3, _password);
    await type(tester, 4, _password);
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 1000));
    await settle(tester);
    await tap(tester, find.text('Фото профілю'));
    await Future<void>.delayed(const Duration(seconds: 3));
    await settle(tester);
    await shot(tester, '04_photo_picker');
    await tap(tester, find.descendant(of: find.byType(GridView), matching: find.byType(GestureDetector)).at(1));
    await Future<void>.delayed(const Duration(seconds: 2));
    await settle(tester);
    await shot(tester, '05_register_filled');

    await tap(tester, find.text('Створити акаунт'));
    await waitFor(tester, find.text('Акаунт створено'));
    await shot(tester, '06_register_done');
    await tap(tester, find.text('Добре'));
    await waitFor(tester, find.text('Привіт, Олександр'));
    await Future<void>.delayed(const Duration(seconds: 2));
    await settle(tester);
    await shot(tester, '07_home');

    // профіль
    await tap(tester, find.text('Профіль').last);
    await Future<void>.delayed(const Duration(seconds: 2));
    await settle(tester);
    await shot(tester, '08_profile');

    // редагування: ім’я + своє посилання на фото
    await tap(tester, find.text('Олександр Коваленко'));
    await type(tester, 0, '');
    await tester.tap(find.text('Зберегти'));
    await settle(tester);
    await shot(tester, '09_edit_validation');
    await type(tester, 0, 'Олександр Коваль');
    // знімаємо фокус, щоб поле перевірилось ще раз і стара помилка зникла
    FocusManager.instance.primaryFocus?.unfocus();
    await settle(tester);
    await tap(tester, find.text('Змінити фото'));
    await tap(tester, find.text('Своє посилання'));
    await tester.enterText(find.byType(TextFormField).last, 'http://example.com/me.png');
    await tap(tester, find.text('Переглянути'));
    await shot(tester, '10_photo_url_error');
    await tester.enterText(
      find.byType(TextFormField).last,
      'https://api.dicebear.com/9.x/lorelei/png?seed=Kovalenko&backgroundColor=d9e3ef&size=256',
    );
    await tap(tester, find.text('Переглянути'));
    await Future<void>.delayed(const Duration(seconds: 3));
    await settle(tester);
    await shot(tester, '11_photo_url_preview');
    await tap(tester, find.text('Використати'));
    // текст поставили напряму в контролер, тож перевіряємо форму ще раз
    tester.state<FormState>(find.byType(Form)).validate();
    FocusManager.instance.primaryFocus?.unfocus();
    await Future<void>.delayed(const Duration(seconds: 2));
    await settle(tester);
    await shot(tester, '12_edit_profile');
    await tap(tester, find.text('Зберегти'));
    await waitFor(tester, find.text('Дані збережено'));
    await tap(tester, find.text('Добре'));
    await tester.drag(find.byType(Scrollable).hitTestable().first, const Offset(0, 800));
    await Future<void>.delayed(const Duration(seconds: 2));
    await settle(tester);
    await shot(tester, '13_profile_updated');

    // зміна пароля: спершу неправильний поточний
    await tap(tester, find.text('Олександр Коваль'));
    await tap(tester, find.text('Змінити пароль'));
    await type(tester, 0, 'Wrongpass1');
    await type(tester, 1, _newPassword);
    await type(tester, 2, _newPassword);
    await tap(tester, find.text('Зберегти пароль'));
    await waitFor(tester, find.text('Поточний пароль неправильний.'));
    await shot(tester, '14_change_password_error');
    await type(tester, 0, _password);
    await tap(tester, find.text('Зберегти пароль'));
    await waitFor(tester, find.text('Пароль змінено'));
    await shot(tester, '15_password_changed');
    await tap(tester, find.text('Добре'));
    await back(tester);

    // тестова помилка для crashlytics
    await tap(tester, find.text('Надіслати тестову помилку'));
    await waitFor(tester, find.text('Помилку записано'));
    await shot(tester, '16_test_error');
    await tap(tester, find.text('Добре'));

    // вихід → екран входу
    await tap(tester, find.text('Вийти'));
    await waitFor(tester, find.text('Спільне обладнання'));

    // відновлення пароля
    await type(tester, 0, _email);
    await tap(tester, find.text('Забули пароль?'));
    await tap(tester, find.text('Надіслати посилання'));
    await waitFor(tester, find.text('Лист надіслано'));
    await shot(tester, '17_forgot_sent');
    await back(tester);

    // вхід новим паролем
    await type(tester, 0, _email);
    await type(tester, 1, _newPassword);
    await tap(tester, find.text('Увійти'));
    await waitFor(tester, find.text('Привіт, Олександр'));
    expect(FirebaseAuth.instance.currentUser?.displayName, 'Олександр Коваль');
  });
}
