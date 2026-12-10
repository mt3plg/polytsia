import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/app.dart';
import 'app/dependencies.dart';
import 'core/data/repositories/firebase_auth_repository.dart';
import 'core/services/analytics_service.dart';
import 'core/services/crash_reporter.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // помилки, які зловив сам flutter (build, layout, обробники натискань)
  FlutterError.onError = FirebaseCrashlytics.instance.recordFlutterFatalError;
  // все інше, що вилетіло з асинхронного коду
  PlatformDispatcher.instance.onError = (error, stack) {
    FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
    return true;
  };

  // локальне сховище: профіль, обране, налаштування каталогу й сповіщень
  final prefs = await SharedPreferences.getInstance();

  runApp(
    PolytsiaApp(
      deps: AppDependencies.demo(
        auth: FirebaseAuthRepository(),
        prefs: prefs,
        analytics: AnalyticsService(FirebaseAnalytics.instance),
        crashReporter: CrashReporter(FirebaseCrashlytics.instance),
        // невелика затримка, як у справжнього сервера: видно стани завантаження
        latency: const Duration(milliseconds: 300),
      ),
    ),
  );
}
