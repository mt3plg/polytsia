import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/services.dart' show appFlavor;
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:polytsia/app/app.dart';
import 'package:polytsia/app/dependencies.dart';
import 'package:polytsia/app/environment.dart';
import 'package:polytsia/core/data/repositories/firebase_auth_repository.dart';
import 'package:polytsia/core/services/analytics_service.dart';
import 'package:polytsia/core/services/crash_reporter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support.dart';
import 'test_accounts.dart';

// лабораторна 7: той самий код у двох середовищах, flavor задає лише команда запуску
// flutter test integration_test/flavor_test.dart --flavor dev -d <simulator>
// flutter test integration_test/flavor_test.dart --flavor prod -d <simulator>
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('середовище з --flavor', (tester) async {
    final env = AppEnvironment.current;
    debugPrint('FLAVOR:$appFlavor ENV:${env.name}');
    await Firebase.initializeApp(options: env.firebaseOptions);
    final options = Firebase.app().options;
    debugPrint('FIREBASE_APP:${options.appId} BUNDLE:${options.iosBundleId}');
    await FirebaseAuth.instance.signOut();
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();

    await tester.pumpWidget(
      PolytsiaApp(
        environment: env,
        deps: AppDependencies.firebase(
          auth: FirebaseAuthRepository(),
          prefs: prefs,
          analytics: AnalyticsService(FirebaseAnalytics.instance),
          crashReporter: CrashReporter(FirebaseCrashlytics.instance),
        ),
      ),
    );
    await settle(tester);
    expect(tester.widget<MaterialApp>(find.byType(MaterialApp)).title, env.title);

    // вхід під студентом: обидва середовища працюють з тим самим проєктом firebase
    await type(tester, 0, studentAccount.email);
    await type(tester, 1, testPassword);
    await tap(tester, find.text('Увійти'));
    await waitFor(tester, find.text('Привіт, ${studentAccount.name.split(' ').first}'));
    await Future<void>.delayed(const Duration(seconds: 2));
    await shot(tester, 'L7_${env.name}_home');

    await tap(tester, find.text('Профіль').last);
    await tester.drag(vertical.last, const Offset(0, -3000));
    await Future<void>.delayed(const Duration(seconds: 1));
    await settle(tester);
    expect(find.text('Аварійне завершення'), env.developerTools ? findsOneWidget : findsNothing);
    await shot(tester, 'L7_${env.name}_profile');

    await tap(tester, find.text('Вийти'));
    await waitFor(tester, find.text('Спільне обладнання'));
  });
}
