import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:polytsia/core/widgets/brand_switch.dart';
import 'package:polytsia/features/notifications/bloc/notifications_bloc.dart';
import 'package:polytsia/features/notifications/notifications_screen.dart';
import 'package:polytsia/core/data/models/models.dart';
import 'package:polytsia/core/data/repositories/booking_repository.dart';
import 'package:polytsia/core/utils/scan_codes.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers.dart';

Future<void> _tab(WidgetTester tester, String label) async {
  await tester.tap(find.text(label).last);
  await tester.pumpAndSettle();
}

// вертикальний список на передньому плані (горизонтальні стрічки чипів пропускаємо)
final _vertical = find.byWidgetPredicate((w) => w is Scrollable && w.axisDirection == AxisDirection.down).hitTestable();

Future<void> _tapVisible(WidgetTester tester, Finder finder, {double delta = 200}) async {
  await tester.scrollUntilVisible(finder, delta, scrollable: _vertical.last);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

// сітка каталогу будує лише видиме — спершу докручуємо
Future<void> _open(WidgetTester tester, String name) => _tapVisible(tester, find.text(name));

void _back(WidgetTester tester) => tester.state<NavigatorState>(find.byType(Navigator).first).pop();

void main() {
  testWidgets('каталог → картка → обране зберігається на пристрої', (tester) async {
    await pumpTestApp(tester, signedIn: testUser);
    await _tab(tester, 'Каталог');
    await _open(tester, 'Sony A7 IV');
    expect(find.text('Забронювати'), findsOneWidget);
    expect(find.text('У КОМПЛЕКТІ'), findsOneWidget);

    await tester.tap(find.byTooltip('В обране'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Прибрати з обраного'), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getStringList('favorites.${testUser.uid}'), ['sony-a7']);

    _back(tester);
    await tester.pumpAndSettle();
    // фільтр «Обране» показує лише її
    await _tapVisible(tester, find.textContaining('Обране'), delta: -200);
    expect(find.text('Sony A7 IV'), findsOneWidget);
    expect(find.text('Canon EOS R6'), findsNothing);
  });

  testWidgets('річ на сервісі не можна забронювати', (tester) async {
    await pumpTestApp(tester, signedIn: testUser);
    await _tab(tester, 'Каталог');
    await _open(tester, 'Prusa MK4');
    final button = tester.widget<InkWell>(
      find.ancestor(of: find.text('Забронювати'), matching: find.byType(InkWell)).first,
    );
    expect(button.onTap, isNull);
    expect(find.text('Сервіс'), findsWidgets);
  });

  testWidgets('створення бронювання з картки: аркуш, перевірка, запис, видно у вкладці', (tester) async {
    final app = await pumpTestApp(tester, signedIn: testUser);
    await _tab(tester, 'Каталог');
    await _open(tester, 'Dell XPS 13');
    await tester.tap(find.text('Забронювати'));
    await tester.pumpAndSettle();
    expect(find.text('Бронювання'), findsWidgets);
    expect(find.textContaining('Перетинів немає'), findsOneWidget);

    // день, мета, коментар
    final tomorrow = testNow.add(const Duration(days: 1));
    await tester.tap(find.text('${tomorrow.day}').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Курсова'));
    await tester.enterText(find.byType(TextField).last, 'Робота над дипломом');
    await tester.pumpAndSettle();
    await _tapVisible(tester, find.textContaining('Підтвердити ·'));
    expect(find.textContaining('Заявку надіслано'), findsOneWidget);

    final repo = app.deps.bookings as InMemoryBookingRepository;
    final created = repo.snapshot.last;
    expect(created.equipmentId, 'dell-xps');
    expect(created.purpose, 'Курсова');
    expect(created.note, 'Робота над дипломом');
    expect(created.status, BookingStatus.pending);
    expect(created.start.day, tomorrow.day);

    _back(tester);
    await tester.pumpAndSettle();
    await _tab(tester, 'Бронювання');
    await tester.tap(find.text('Майбутні'));
    await tester.pumpAndSettle();
    expect(find.text('Dell XPS 13'), findsOneWidget);
  });

  testWidgets('бронювання: деталі, зміна часу, скасування через аркуш дій', (tester) async {
    final app = await pumpTestApp(tester, signedIn: testUser);
    final repo = app.deps.bookings as InMemoryBookingRepository;
    await _tab(tester, 'Бронювання');
    expect(find.text('Canon EOS R6'), findsOneWidget);
    expect(find.text('QR-код'), findsOneWidget);
    await tester.tap(find.text('QR-код'));
    await tester.pumpAndSettle();
    expect(find.text('Покажіть код лаборанту під час видачі'), findsOneWidget);
    _back(tester);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Майбутні'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Epson EB-X49'));
    await tester.pumpAndSettle();
    expect(find.text('Змінити час'), findsOneWidget);

    // зміна мети через аркуш
    await tester.tap(find.text('Змінити час'));
    await tester.pumpAndSettle();
    expect(find.text('Зміна бронювання'), findsOneWidget);
    await tester.tap(find.text('Захід'));
    await tester.pumpAndSettle();
    await _tapVisible(tester, find.textContaining('Зберегти ·'));
    expect(repo.snapshot.firstWhere((b) => b.id == '${testUser.uid}-b2').purpose, 'Захід');
    expect(find.text('Бронювання змінено.'), findsOneWidget);

    // скасування
    await tester.tap(find.text('Скасувати бронювання'));
    await tester.pumpAndSettle();
    expect(find.text('Скасувати бронювання?'), findsOneWidget);
    await tester.tap(find.text('Скасувати бронювання').last);
    await tester.pumpAndSettle();
    expect(repo.snapshot.firstWhere((b) => b.id == '${testUser.uid}-b2').status, BookingStatus.cancelled);
    expect(find.textContaining('Бронювання скасовано'), findsOneWidget);
    expect(find.text('Забронювати знову'), findsOneWidget);
  });

  testWidgets('зміна заявки, що ще чекає, не каже «заявку надіслано»', (tester) async {
    await pumpTestApp(tester, signedIn: testUser);
    await _tab(tester, 'Бронювання');
    await tester.tap(find.text('Майбутні'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rode NT-USB'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Змінити час'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Навчання'));
    await tester.pumpAndSettle();
    await _tapVisible(tester, find.textContaining('Зберегти ·'));
    expect(find.text('Бронювання змінено.'), findsOneWidget);
    expect(find.textContaining('Заявку надіслано'), findsNothing);
  });

  testWidgets('продовження виданого на годину', (tester) async {
    final app = await pumpTestApp(tester, signedIn: testUser);
    final repo = app.deps.bookings as InMemoryBookingRepository;
    final before = repo.snapshot.firstWhere((b) => b.id == '${testUser.uid}-b1').end;
    await _tab(tester, 'Бронювання');
    await tester.tap(find.text('Canon EOS R6'));
    await tester.pumpAndSettle();
    await _tapVisible(tester, find.text('Продовжити на 1 год'));
    expect(repo.snapshot.firstWhere((b) => b.id == '${testUser.uid}-b1').end, before.add(const Duration(hours: 1)));
    expect(find.textContaining('Продовжено до'), findsOneWidget);
  });

  testWidgets('профіль: телефон і група зберігаються локально, роль лише для читання', (tester) async {
    final app = await pumpTestApp(tester, signedIn: testUser);
    await _tab(tester, 'Профіль');
    expect(find.text('Адміністрування'.toUpperCase()), findsNothing);
    await tester.tap(find.text('Олександр Коваленко'));
    await tester.pumpAndSettle();

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(2), '12345');
    await _tapVisible(tester, find.text('Зберегти'));
    expect(find.text('Формат: +380 XX XXX XX XX'), findsOneWidget);

    await tester.enterText(fields.at(2), '+380 67 214 03 31');
    await tester.enterText(fields.at(3), 'ПЗ-33');
    await _tapVisible(tester, find.text('Зберегти'));
    expect(find.text('Дані збережено'), findsOneWidget);
    await tester.tap(find.text('Добре'));
    await tester.pumpAndSettle();
    expect(find.textContaining('ПЗ-33'), findsOneWidget);

    final saved = await app.deps.profiles.load(testUser.uid);
    expect(saved.group, 'ПЗ-33');
    expect(saved.phone, '+380 67 214 03 31');
    expect(saved.role, UserRole.student);
  });

  testWidgets('сповіщення: відкрити, позначити все, вимкнути push', (tester) async {
    await pumpTestApp(tester, signedIn: testUser);
    await tester.tap(find.byTooltip(RegExp('^Сповіщення')));
    await tester.pumpAndSettle();
    expect(find.text('РАНІШЕ'), findsOneWidget);
    await tester.tap(find.byTooltip('Позначити все прочитаним'));
    await tester.pumpAndSettle();
    final bloc = BlocProvider.of<NotificationsBloc>(tester.element(find.byType(NotificationsScreen)));
    expect(bloc.state.unread, 0);

    await _tapVisible(tester, find.byType(BrandSwitch));
    final prefs = await SharedPreferences.getInstance();
    // налаштування зберігається в профілі користувача
    expect(prefs.getString('profile.${testUser.uid}'), contains('"pushEnabled":false'));
    expect(find.textContaining('Push вимкнено'), findsOneWidget);
  });

  group('лаборант', () {
    testWidgets('обладнання: створити, змінити, видалити', (tester) async {
      await pumpTestApp(tester, signedIn: testUser, prefs: adminPrefs(testUser.uid));
      await _tab(tester, 'Профіль');
      await _tapVisible(tester, find.text('Обладнання'));
      expect(find.text('Усього: 11'.toUpperCase()), findsOneWidget);

      // створення: спершу порожня форма показує помилки
      await tester.tap(find.byTooltip('Додати обладнання'));
      await tester.pumpAndSettle();
      expect(find.text('Нове обладнання'), findsOneWidget);
      await tester.tap(find.byTooltip('Зберегти'));
      await tester.pumpAndSettle();
      expect(find.text('Вкажіть назву'), findsOneWidget);
      expect(find.text('Оберіть категорію'), findsOneWidget);
      expect(find.text('Вкажіть інвентарний номер'), findsOneWidget);

      await tester.enterText(find.byType(TextFormField).at(0), 'DJI Mini 4 Pro');
      await tester.tap(find.text('Обрати'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).last, 'дрон');
      await tester.tap(find.text('Додати категорію'));
      await tester.pumpAndSettle();
      expect(find.text('Дрон'), findsOneWidget);
      await tester.enterText(find.byType(TextFormField).at(1), 'ДР-0001');
      await tester.enterText(find.byType(TextFormField).at(4), 'ауд. 214');
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Зберегти'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Додано в каталог'), findsOneWidget);
      expect(find.text('DJI Mini 4 Pro'), findsOneWidget);
      expect(find.text('Усього: 12'.toUpperCase()), findsOneWidget);

      // редагування
      await tester.tap(find.text('DJI Mini 4 Pro'));
      await tester.pumpAndSettle();
      expect(find.text('Редагування'), findsOneWidget);
      await tester.enterText(find.byType(TextFormField).at(0), 'DJI Mini 4');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Сервіс'));
      await tester.pumpAndSettle();
      expect(find.text('Сервіс до'), findsOneWidget);
      await tester.tap(find.byTooltip('Зберегти'));
      await tester.pumpAndSettle();
      expect(find.text('Зміни збережено'), findsOneWidget);
      expect(find.text('DJI Mini 4'), findsOneWidget);

      // видалення
      await tester.tap(find.text('DJI Mini 4'));
      await tester.pumpAndSettle();
      await _tapVisible(tester, find.text('Видалити з каталогу'));
      expect(find.text('Видалити з каталогу?'), findsOneWidget);
      await tester.tap(find.text('Видалити'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Видалено з каталогу'), findsOneWidget);
      expect(find.text('DJI Mini 4'), findsNothing);
      expect(find.text('Усього: 11'.toUpperCase()), findsOneWidget);
    });

    testWidgets('незбережені зміни: підтвердження перед закриттям', (tester) async {
      await pumpTestApp(tester, signedIn: testUser, prefs: adminPrefs(testUser.uid));
      await _tab(tester, 'Профіль');
      await _tapVisible(tester, find.text('Обладнання'));
      await tester.tap(find.text('Canon EOS R6'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).at(0), 'Canon R6');
      await tester.tap(find.byTooltip('Закрити'));
      await tester.pumpAndSettle();
      expect(find.text('Скасувати зміни?'), findsOneWidget);
      await tester.tap(find.text('Редагувати далі'));
      await tester.pumpAndSettle();
      expect(find.text('Редагування'), findsOneWidget);
      await tester.tap(find.byTooltip('Закрити'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Не зберігати'));
      await tester.pumpAndSettle();
      expect(find.text('Canon EOS R6'), findsOneWidget);
    });

    testWidgets('заявки: підтвердити, відхилити з причиною, видати', (tester) async {
      final app = await pumpTestApp(tester, signedIn: testUser, prefs: adminPrefs(testUser.uid));
      final repo = app.deps.bookings as InMemoryBookingRepository;
      await _tab(tester, 'Профіль');
      await _tapVisible(tester, find.text('Заявки'));
      expect(find.text('Марія Шевчук'), findsOneWidget);
      expect(find.textContaining('Перетин 08:00–10:00'), findsOneWidget);
      expect(find.text('«Тестування VR-застосунку для курсової»'), findsOneWidget);

      // перша картка — найсвіжіша заявка (o4)
      await tester.tap(find.text('Підтвердити').first);
      await tester.pumpAndSettle();
      expect(repo.snapshot.firstWhere((b) => b.id == 'o4').status, BookingStatus.confirmed);
      expect(find.textContaining('Підтверджено: Meta Quest 3'), findsOneWidget);

      // o6 конфліктує — відхиляємо
      await tester.tap(find.text('Відхилити').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Перетин з іншим бронюванням'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Відхилити заявку'));
      await tester.pumpAndSettle();
      final o6 = repo.snapshot.firstWhere((b) => b.id == 'o6');
      expect(o6.status, BookingStatus.rejected);
      expect(o6.rejectReason, 'Перетин з іншим бронюванням');

      // підтверджені → видати
      await tester.tap(find.text('Підтверджені'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Видати').first);
      await tester.pumpAndSettle();
      expect(repo.snapshot.where((b) => b.status == BookingStatus.issued).length, greaterThan(2));
    });

    testWidgets('видача за QR: код з пропуску переводить підтверджене бронювання у «Видано»', (tester) async {
      final app = await pumpTestApp(tester, signedIn: testUser, prefs: adminPrefs(testUser.uid));
      final repo = app.deps.bookings as InMemoryBookingRepository;
      await _tab(tester, 'Профіль');
      await _tapVisible(tester, find.text('Заявки'));
      await tester.tap(find.byTooltip('Сканувати QR'));
      await tester.pumpAndSettle();
      expect(find.text('Видача за QR-кодом'), findsOneWidget);
      // у тестах камери немає — код вводимо вручну, як з пошкодженого пропуску
      await tester.tap(find.text('Ввести вручну'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(CupertinoTextField), ScanCodes.bookingShort('o1'));
      await tester.tap(find.text('Готово'));
      await tester.pumpAndSettle();
      expect(repo.snapshot.firstWhere((b) => b.id == 'o1').status, BookingStatus.issued);
      expect(find.textContaining('Видано: Epson'), findsOneWidget);
    });
  });

  testWidgets('каталог: інвентарний номер з бірки відкриває картку', (tester) async {
    await pumpTestApp(tester, signedIn: testUser);
    await _tab(tester, 'Каталог');
    await tester.tap(find.byTooltip('Сканувати бірку'));
    await tester.pumpAndSettle();
    expect(find.text('Інвентарна бірка'), findsOneWidget);
    await tester.tap(find.text('Ввести вручну'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(CupertinoTextField), ' фт-0142 ');
    await tester.tap(find.text('Готово'));
    await tester.pumpAndSettle();
    expect(find.text('Canon EOS R6'), findsWidgets);
    expect(find.text('Забронювати'), findsOneWidget);
    expect(find.textContaining('Відповідальна особа'), findsOneWidget);
  });
}
