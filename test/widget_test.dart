import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:polytsia/app/app.dart';
import 'package:polytsia/features/auth/password_rules.dart';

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

  testWidgets('«Увійти» відкриває головний екран з вкладками', (tester) async {
    await tester.pumpWidget(const PolytsiaApp());
    expect(find.text('Спільне обладнання'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('Увійти'), 200, scrollable: find.byType(Scrollable).first);
    await tester.tap(find.text('Увійти'));
    await tester.pumpAndSettle();

    expect(find.text('Привіт, Олександре'), findsOneWidget);
    expect(find.text('Активне бронювання'.toUpperCase()), findsOneWidget);
    expect(find.text('Профіль'), findsWidgets);
  });

  testWidgets('профіль → редагування → зміна пароля', (tester) async {
    await tester.pumpWidget(const PolytsiaApp());
    await tester.scrollUntilVisible(find.text('Увійти'), 200, scrollable: find.byType(Scrollable).first);
    await tester.tap(find.text('Увійти'));
    await tester.pumpAndSettle();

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
  });
}
