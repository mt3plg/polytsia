import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:polytsia/app/app.dart';
import 'package:polytsia/app/dependencies.dart';
import 'package:polytsia/app/environment.dart';
import 'package:polytsia/core/data/models/models.dart';
import 'package:polytsia/core/services/clock.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_auth_repository.dart';

// середа, 11 листопада 2026, 09:30 — усі тести бачать той самий «зараз»
final testNow = DateTime(2026, 11, 11, 9, 30);

const testUser = AppUser(uid: 'uid-test', email: 'o.kovalenko@example.com', displayName: 'Олександр Коваленко');

class TestApp {
  TestApp(this.deps, this.auth, this.clock);

  final AppDependencies deps;
  final FakeAuthRepository auth;
  final FixedClock clock;
}

// застосунок з демо-даними, фейковим входом і фіксованим часом
Future<TestApp> pumpTestApp(
  WidgetTester tester, {
  AppUser? signedIn,
  Map<String, Object> prefs = const {},
  AppEnvironment environment = AppEnvironment.prod,
}) async {
  // тестовий шрифт Ahem ширший за справжній, тому екран ширший за телефон
  tester.view.physicalSize = const Size(1200, 2600);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues(prefs);
  final sp = await SharedPreferences.getInstance();
  final auth = FakeAuthRepository(signedIn: signedIn);
  final clock = FixedClock(testNow);
  final deps = AppDependencies.demo(auth: auth, prefs: sp, clock: clock);
  await tester.pumpWidget(PolytsiaApp(deps: deps, environment: environment));
  await tester.pumpAndSettle();
  return TestApp(deps, auth, clock);
}

// профіль лаборанта, щоб бачити адмінку
Map<String, Object> adminPrefs(String uid) => {
  'profile.$uid': '{"phone":"","group":"Кафедра ПЗ","role":"labAssistant"}',
};
