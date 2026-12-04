import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'app/app.dart';
import 'core/services/analytics_service.dart';
import 'core/services/crash_reporter.dart';
import 'core/services/firebase_auth_repository.dart';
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

  runApp(
    PolytsiaApp(
      authRepository: FirebaseAuthRepository(),
      analytics: AnalyticsService(FirebaseAnalytics.instance),
      crashReporter: CrashReporter(FirebaseCrashlytics.instance),
    ),
  );
}
