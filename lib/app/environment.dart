import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/services.dart' show appFlavor;

import '../firebase_options.dart';
import '../firebase_options_dev.dart';

// середовище виконання. flavor задає команда запуску: flutter run --flavor dev | prod.
// нативну частину (bundle id, назва, іконка, GoogleService-Info.plist) налаштовують
// конфігурації Xcode *-dev і *-prod, а тут — те, що бачить dart-код
enum AppEnvironment {
  dev(title: 'Полиця Dev', developerTools: true),
  prod(title: 'Полиця', developerTools: false);

  const AppEnvironment({required this.title, required this.developerTools});

  // назва в перемикачі застосунків
  final String title;

  // розділ «Для розробника» у профілі: тестова помилка й аварійне завершення для crashlytics
  final bool developerTools;

  // ios-застосунок firebase (цільова платформа з лр2 — ios): окремий для кожного середовища, проєкт і база спільні
  FirebaseOptions get firebaseOptions => switch (this) {
    dev => DevFirebaseOptions.ios,
    prod => DefaultFirebaseOptions.ios,
  };

  // без --flavor (тести, запуск з IDE) — як у production
  static AppEnvironment get current => fromFlavor(appFlavor);

  static AppEnvironment fromFlavor(String? flavor) => flavor == 'dev' ? dev : prod;
}
