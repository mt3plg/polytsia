import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:polytsia/app/app.dart';
import 'package:polytsia/app/dependencies.dart';
import 'package:polytsia/core/data/repositories/firebase_auth_repository.dart';
import 'package:polytsia/core/services/analytics_service.dart';
import 'package:polytsia/core/services/crash_reporter.dart';
import 'package:polytsia/core/widgets/brand_switch.dart';
import 'package:polytsia/firebase_options.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support.dart';

// лабораторна 5: усі екрани, CRUD бронювань і обладнання, заявки, локальне сховище.
// flutter test integration_test/lab5_flow_test.dart -d <simulator>

const _email = 'i.petrenko.lab@example.com';
const _password = 'Polytsia2026';

Future<void> _cleanup() async {
  try {
    final cred = await FirebaseAuth.instance.signInWithEmailAndPassword(email: _email, password: _password);
    await cred.user!.delete();
  } on FirebaseAuthException {
    await FirebaseAuth.instance.signOut();
  }
}

Future<void> _pause(WidgetTester tester, [int seconds = 1]) async {
  await Future<void>.delayed(Duration(seconds: seconds));
  await settle(tester);
}

Future<void> _top(WidgetTester tester, [double by = 3000]) async {
  await tester.drag(vertical.last, Offset(0, by));
  await _pause(tester);
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('лр5: екрани, бронювання, адміністрування, налаштування на пристрої', (tester) async {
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
          latency: const Duration(milliseconds: 300),
        ),
      ),
    );
    await settle(tester);

    // реєстрація лаборанта: роль зберігається в SharedPreferences
    await tap(tester, find.text('Зареєструватися'));
    await type(tester, 0, 'Ірина Петренко');
    await type(tester, 1, _email);
    await type(tester, 2, '+380 67 555 12 34');
    await type(tester, 3, _password);
    await type(tester, 4, _password);
    await tap(tester, find.text('Лаборант'));
    await tap(tester, find.text('Створити акаунт'));
    await waitFor(tester, find.text('Акаунт створено'));
    await tap(tester, find.text('Добре'));
    await waitFor(tester, find.text('Привіт, Ірина'));
    await _pause(tester, 2);
    await shot(tester, 'L01_home');

    // каталог: GridView, пошук, фільтри
    await tap(tester, find.text('Каталог').last);
    await _pause(tester);
    await shot(tester, 'L02_catalog');
    await tap(tester, find.byTooltip(RegExp('^Фільтри')));
    await tap(tester, find.text('Спочатку вільні'));
    await tap(tester, find.byType(BrandSwitch).last);
    await shot(tester, 'L03_catalog_filters');
    await tap(tester, find.text('Готово'));
    await shot(tester, 'L04_catalog_filtered');
    expect(prefs.getString('catalog.sort'), 'freeFirst');
    expect(prefs.getBool('catalog.only_available'), isTrue);
    await tap(tester, find.byTooltip(RegExp('^Фільтри')));
    await tap(tester, find.text('Скинути'));
    await _top(tester);

    // картка обладнання
    await tap(tester, find.text('Canon EOS R6'));
    await _pause(tester);
    await shot(tester, 'L05_equipment_detail');
    await tap(tester, find.byTooltip('В обране'));
    expect(prefs.getStringList('favorites.${FirebaseAuth.instance.currentUser!.uid}'), ['canon-r6']);
    await tap(tester, find.text('Тиждень ›'));
    await _pause(tester);
    await shot(tester, 'L06_equipment_week');
    await back(tester);
    await back(tester);

    // створення бронювання
    await tap(tester, find.text('Dell XPS 13'));
    await tap(tester, find.text('Забронювати'));
    await _pause(tester);
    final tomorrow = DateTime.now().add(const Duration(days: 1));
    await tester.tap(find.text('${tomorrow.day}').last);
    await settle(tester);
    await tap(tester, find.text('Курсова'));
    await tester.enterText(find.byType(TextField).last, 'Підготовка до захисту');
    FocusManager.instance.primaryFocus?.unfocus();
    await _top(tester, 500);
    await shot(tester, 'L07_booking_create');
    await tap(tester, find.textContaining('Підтвердити ·'));
    await waitFor(tester, find.textContaining('Заявку надіслано'));
    await shot(tester, 'L08_booking_created');
    await back(tester);

    // мої бронювання: три вкладки
    await tap(tester, find.text('Бронювання').last);
    await _pause(tester);
    await shot(tester, 'L09_bookings_active');
    await tap(tester, find.text('QR-код'));
    await _pause(tester);
    await shot(tester, 'L10_booking_qr');
    await back(tester);
    await tap(tester, find.text('Майбутні'));
    await shot(tester, 'L11_bookings_upcoming');

    // перегляд і зміна
    await tap(tester, find.text('Dell XPS 13'));
    await _pause(tester);
    await shot(tester, 'L12_booking_detail');
    await tap(tester, find.text('Змінити час'));
    await tap(tester, find.text('Захід'));
    await _top(tester, 500);
    await shot(tester, 'L13_booking_edit');
    await tap(tester, find.textContaining('Зберегти ·'));
    await waitFor(tester, find.text('Бронювання змінено.'));
    await back(tester);

    // скасування через аркуш дій
    await tap(tester, find.byTooltip('Дії').first);
    await tap(tester, find.text('Скасувати бронювання'));
    await _pause(tester);
    await shot(tester, 'L14_booking_cancel');
    await tap(tester, find.text('Скасувати бронювання').last);
    await waitFor(tester, find.textContaining('Бронювання скасовано'));
    await tap(tester, find.text('Історія'));
    await _pause(tester);
    await shot(tester, 'L15_bookings_history');

    // сповіщення
    await tap(tester, find.text('Головна').last);
    await tap(tester, find.byTooltip(RegExp('^Сповіщення')));
    await _pause(tester);
    await shot(tester, 'L16_notifications');
    await tap(tester, find.byTooltip('Позначити все прочитаним'));
    await back(tester);

    // профіль і редагування
    await tap(tester, find.text('Профіль').last);
    await _pause(tester);
    await shot(tester, 'L17_profile');
    await tap(tester, find.text('Ірина Петренко'));
    await type(tester, 3, 'Кафедра ПЗ');
    FocusManager.instance.primaryFocus?.unfocus();
    await _top(tester);
    await shot(tester, 'L18_profile_edit');
    await tap(tester, find.text('Зберегти'));
    await waitFor(tester, find.text('Дані збережено'));
    await tap(tester, find.text('Добре'));
    expect(prefs.getString('profile.${FirebaseAuth.instance.currentUser!.uid}'), contains('Кафедра ПЗ'));

    // адміністрування: обладнання
    await tap(tester, find.text('Обладнання'));
    await _pause(tester);
    await shot(tester, 'L19_admin_equipment');
    await tap(tester, find.byTooltip('Додати обладнання'));
    await tap(tester, find.byTooltip('Зберегти'));
    await shot(tester, 'L20_equipment_new_validation');
    await type(tester, 0, 'DJI Mini 4 Pro');
    await tap(tester, find.text('Обрати'));
    await type(tester, 5, 'Дрон');
    await tap(tester, find.text('Додати категорію'));
    await type(tester, 1, 'ДР-0001');
    await type(tester, 2, 'Дрон 249 г · відео 4K/60');
    await type(tester, 3, 'Пульт, 3 акумулятори, Кейс');
    await type(tester, 4, 'ауд. 214');
    FocusManager.instance.primaryFocus?.unfocus();
    await tap(tester, find.text('Додати'), delta: -250);
    await _top(tester);
    await shot(tester, 'L21_equipment_new');
    await tap(tester, find.byTooltip('Зберегти'));
    await waitFor(tester, find.textContaining('Додано в каталог'));

    await tap(tester, find.text('Canon EOS R6'));
    await _pause(tester);
    await shot(tester, 'L22_equipment_edit');
    await tap(tester, find.text('Сервіс'));
    await tap(tester, find.byTooltip('Більше'));
    await shot(tester, 'L23_equipment_edit_service');
    await tap(tester, find.byTooltip('Закрити'));
    await shot(tester, 'L24_equipment_discard');
    await tap(tester, find.text('Не зберігати'));

    await tap(tester, find.text('DJI Mini 4 Pro'), delta: -250);
    await tap(tester, find.text('Видалити з каталогу'));
    await _pause(tester);
    await shot(tester, 'L25_equipment_delete');
    await tap(tester, find.text('Видалити'));
    await waitFor(tester, find.textContaining('Видалено з каталогу'));
    await back(tester);

    // адміністрування: заявки
    await tap(tester, find.text('Заявки'));
    await _pause(tester);
    await shot(tester, 'L26_requests_new');
    await tap(tester, find.text('Відхилити').at(1));
    await tap(tester, find.text('Перетин з іншим бронюванням'));
    await shot(tester, 'L27_request_reject');
    await tap(tester, find.text('Відхилити заявку'));
    await _pause(tester);
    await tap(tester, find.text('Підтвердити').first);
    await _pause(tester, 2);
    await tap(tester, find.text('Підтверджені'));
    await shot(tester, 'L28_requests_confirmed');
    await tap(tester, find.text('Видача'));
    await shot(tester, 'L29_requests_issued');
    await back(tester);

    // вихід і прибирання тестового акаунта
    await tap(tester, find.text('Вийти'));
    await waitFor(tester, find.text('Спільне обладнання'));
    await _cleanup();
  });
}
