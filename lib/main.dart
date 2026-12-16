import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/app.dart';
import 'app/dependencies.dart';
import 'app/environment.dart';
import 'core/data/repositories/firebase_auth_repository.dart';
import 'core/services/analytics_service.dart';
import 'core/services/crash_reporter.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // dev чи prod — з команди запуску (--flavor), код не редагується
  final environment = AppEnvironment.current;
  await Firebase.initializeApp(options: environment.firebaseOptions);

  // помилки, які зловив сам flutter (build, layout, обробники натискань)
  FlutterError.onError = FirebaseCrashlytics.instance.recordFlutterFatalError;
  // все інше, що вилетіло з асинхронного коду
  PlatformDispatcher.instance.onError = (error, stack) {
    FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
    return true;
  };

  // налаштування цього пристрою: каталог, обране, остання пошта
  final prefs = await SharedPreferences.getInstance();

  runApp(
    PolytsiaApp(
      environment: environment,
      // дані — у cloud firestore (офлайн-кеш увімкнений за замовчуванням), фото — у firebase storage
      deps: AppDependencies.firebase(
        auth: FirebaseAuthRepository(),
        prefs: prefs,
        analytics: AnalyticsService(FirebaseAnalytics.instance),
        crashReporter: CrashReporter(FirebaseCrashlytics.instance),
      ),
    ),
  );
}
