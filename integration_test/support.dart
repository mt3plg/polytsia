import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

// спільні кроки для сценаріїв на симуляторі.
// рядки «SHOT:назва» ловить скрипт запуску і знімає екран симулятора

Future<void> back(WidgetTester tester) async {
  tester.state<NavigatorState>(find.byType(Navigator).first).pop();
  await settle(tester);
}

Future<void> shot(WidgetTester tester, String name) async {
  await settle(tester);
  debugPrint('SHOT:$name');
  // даємо скрипту час зробити знімок
  await Future<void>.delayed(const Duration(seconds: 3));
}

// чекаємо на віджет, поки йде мережевий запит (pumpAndSettle завис би на крутилці)
Future<void> waitFor(WidgetTester tester, Finder finder, {int seconds = 20}) async {
  for (var i = 0; i < seconds * 10; i++) {
    await tester.pump();
    await Future<void>.delayed(const Duration(milliseconds: 100));
    if (finder.evaluate().isNotEmpty) return;
  }
  throw TestFailure('не дочекались $finder');
}

Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.pump();
    await Future<void>.delayed(const Duration(milliseconds: 60));
  }
}

// вертикальний список на передньому плані; горизонтальні стрічки чипів пропускаємо
final vertical = find.byWidgetPredicate((w) => w is Scrollable && w.axisDirection == AxisDirection.down).hitTestable();

Future<void> tap(WidgetTester tester, Finder finder, {double delta = 250}) async {
  // ListView і сітка будують лише видиме, тож спершу докручуємо до елемента
  if (finder.hitTestable().evaluate().isEmpty) {
    await tester.scrollUntilVisible(finder, delta, scrollable: vertical.last);
  }
  await tester.ensureVisible(finder);
  await settle(tester);
  await tester.tap(finder);
  await settle(tester);
}

Future<void> type(WidgetTester tester, int index, String text) async {
  final field = find.byType(TextFormField).at(index);
  await tester.ensureVisible(field);
  await tester.enterText(field, text);
  await settle(tester);
  // на симуляторі справжня клавіатура інколи перебиває введення з тесту —
  // тоді ставимо текст прямо в контролер, TextFormField це теж підхоплює
  final editable = tester.widget<EditableText>(find.descendant(of: field, matching: find.byType(EditableText)));
  if (editable.controller.text != text) {
    editable.controller.text = text;
    await settle(tester);
  }
}
