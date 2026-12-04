import 'package:firebase_crashlytics/firebase_crashlytics.dart';

// обгортка над crashlytics, у тестах вимкнена
class CrashReporter {
  CrashReporter(FirebaseCrashlytics crashlytics) : _crashlytics = crashlytics;

  const CrashReporter.disabled() : _crashlytics = null;

  final FirebaseCrashlytics? _crashlytics;

  Future<void> setUser(String? uid) async => _crashlytics?.setUserIdentifier(uid ?? '');

  // нефатальна: застосунок працює далі
  Future<void> recordNonFatal(Object error, StackTrace stack, {required String reason}) async =>
      _crashlytics?.recordError(error, stack, reason: reason, fatal: false);

  // для перевірки інтеграції: справжній виняток, який долетить у консоль
  Future<void> sendTestError() async {
    await _crashlytics?.log('test error from profile screen');
    try {
      throw StateError('Тестова помилка Полиці: перевірка Crashlytics');
    } catch (e, st) {
      await _crashlytics?.recordError(e, st, reason: 'тестова кнопка в профілі', fatal: false);
    }
  }

  // аварійне завершення, теж лише для перевірки
  void crash() => _crashlytics?.crash();
}
