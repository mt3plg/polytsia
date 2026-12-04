import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:polytsia/app/app.dart';
import 'package:polytsia/core/data/models.dart';
import 'package:polytsia/core/forms/validators.dart';
import 'package:polytsia/features/auth/password_rules.dart';

import 'fake_auth_repository.dart';

// високий екран, щоб форма входу влізла без прокрутки
Future<void> _pumpApp(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1200, 2600);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(PolytsiaApp(authRepository: FakeAuthRepository()));
}

Future<void> _signIn(WidgetTester tester, {String password = 'Polytsia1'}) async {
  await tester.enterText(find.byType(EditableText).at(0), 'o.kovalenko@lpnu.ua');
  await tester.enterText(find.byType(EditableText).at(1), password);
  await tester.scrollUntilVisible(find.text('Увійти'), 200, scrollable: find.byType(Scrollable).first);
  await tester.tap(find.text('Увійти'));
  await tester.pumpAndSettle();
}

void main() {
  group('PasswordRules', () {
    test('надійність зростає з виконанням правил', () {
      expect(PasswordRules.strength(''), 0);
      expect(PasswordRules.strength('abc'), 1);
      expect(PasswordRules.strength('abcdefgh'), 2);
      expect(PasswordRules.strength('Abcdefgh'), 3);
      expect(PasswordRules.strength('Abcdefg1'), 4);
    });

    test('кирилиця враховується як великі й малі літери', () {
      expect(PasswordRules.mixedCase('Полиця'), isTrue);
      expect(PasswordRules.mixedCase('полиця'), isFalse);
    });
  });

  group('Validators', () {
    test('пошта', () {
      expect(Validators.email(''), isNotNull);
      expect(Validators.email('name@'), isNotNull);
      expect(Validators.email('o.kovalenko@lpnu.ua'), isNull);
    });

    test('ім’я та прізвище', () {
      expect(Validators.fullName(''), isNotNull);
      expect(Validators.fullName('Олександр'), isNotNull);
      expect(Validators.fullName('Олександр Коваленко'), isNull);
      expect(Validators.fullName('R2D2 Droid'), isNotNull);
    });

    test('телефон необов’язковий, але має бути українським', () {
      expect(Validators.phone(''), isNull);
      expect(Validators.phone('+380 67 214 03 31'), isNull);
      expect(Validators.phone('12345'), isNotNull);
    });

    test('повтор пароля і посилання на фото', () {
      expect(Validators.repeat(() => 'Abcdefg1')('Abcdefg1'), isNull);
      expect(Validators.repeat(() => 'Abcdefg1')('Abcdefg2'), isNotNull);
      expect(Validators.httpsUrl('http://x.com/a.png'), isNotNull);
      expect(Validators.httpsUrl('https://x.com/a.png'), isNull);
    });
  });

  testWidgets('порожня форма входу показує помилки під полями', (tester) async {
    await _pumpApp(tester);
    await tester.scrollUntilVisible(find.text('Увійти'), 200, scrollable: find.byType(Scrollable).first);
    await tester.tap(find.text('Увійти'));
    await tester.pumpAndSettle();
    expect(find.text('Вкажіть пошту'), findsOneWidget);
    expect(find.text('Введіть пароль'), findsOneWidget);

    // помилка зникає під час введення, без виходу з поля
    await tester.enterText(find.byType(EditableText).at(1), 'Polytsia1');
    await tester.pump();
    expect(find.text('Введіть пароль'), findsNothing);
    expect(find.text('Вкажіть пошту'), findsOneWidget);
  });

  testWidgets('реєстрація перевіряє всі поля, навіть ті, що прокрутились угору', (tester) async {
    await _pumpApp(tester);
    await tester.tap(find.text('Зареєструватися'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Створити акаунт'), 300, scrollable: find.byType(Scrollable).first);
    await tester.tap(find.text('Створити акаунт'));
    await tester.pumpAndSettle();
    expect(find.text('Вкажіть ім’я та прізвище'), findsOneWidget);
    expect(find.text('Вкажіть пошту'), findsOneWidget);
    expect(find.text('Повторіть пароль'), findsOneWidget);
  });

  testWidgets('неправильний пароль → повідомлення, правильний → головна', (tester) async {
    await _pumpApp(tester);
    await _signIn(tester, password: 'wrong');
    expect(find.text('Неправильна пошта або пароль.'), findsOneWidget);

    await _signIn(tester);
    expect(find.text('Привіт, Олександр'), findsOneWidget);
    expect(find.text('Активне бронювання'.toUpperCase()), findsOneWidget);
  });

  testWidgets('профіль → редагування → зміна пароля, потім вихід', (tester) async {
    await _pumpApp(tester);
    await _signIn(tester);

    await tester.tap(find.text('Профіль').last);
    await tester.pumpAndSettle();
    expect(find.text('Олександр Коваленко'), findsOneWidget);

    await tester.tap(find.text('Олександр Коваленко'));
    await tester.pumpAndSettle();
    expect(find.text('Змінити фото'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('Змінити пароль'), 200, scrollable: find.byType(Scrollable).first);
    await tester.tap(find.text('Змінити пароль'));
    await tester.pumpAndSettle();
    expect(find.text('Зміна пароля'), findsOneWidget);
    expect(find.text('ПОТОЧНИЙ ПАРОЛЬ'), findsOneWidget);

    // назад у профіль і вихід
    final navigator = tester.state<NavigatorState>(find.byType(Navigator).first);
    navigator
      ..pop()
      ..pop();
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Вийти'), 200, scrollable: find.byType(Scrollable).last);
    await tester.tap(find.text('Вийти'));
    await tester.pumpAndSettle();
    expect(find.text('Спільне обладнання'), findsOneWidget);
  });
  testWidgets('збережена сесія відкриває головну без екрана входу під нею', (tester) async {
    tester.view.physicalSize = const Size(1200, 2600);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    const user = AppUser(uid: 'uid-restored-test', email: 'o.kovalenko@lpnu.ua', displayName: 'Олександр Коваленко');
    await tester.pumpWidget(PolytsiaApp(authRepository: FakeAuthRepository(signedIn: user)));
    await tester.pumpAndSettle();
    expect(find.text('Привіт, Олександр'), findsOneWidget);
    expect(tester.state<NavigatorState>(find.byType(Navigator).first).canPop(), isFalse);

    // кнопки-заглушки не мовчать
    await tester.tap(find.byTooltip('Сповіщення'));
    await tester.pump();
    expect(find.text('Сповіщення — розділ у розробці'), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 3));

    // пошук у каталозі
    await tester.tap(find.text('Каталог').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(EditableText).first, 'epson');
    await tester.pumpAndSettle();
    expect(find.text('Epson EB-X49'), findsOneWidget);
    expect(find.text('Canon EOS R6'), findsNothing);
    await tester.enterText(find.byType(EditableText).first, 'нема такого');
    await tester.pumpAndSettle();
    expect(find.text('Нічого не знайдено'), findsOneWidget);
  });
}
