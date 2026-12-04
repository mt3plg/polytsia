import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/widgets.dart';

// обгортка над firebase analytics. без firebase (тести) просто нічого не робить
class AnalyticsService {
  AnalyticsService(FirebaseAnalytics analytics) : _analytics = analytics;

  const AnalyticsService.disabled() : _analytics = null;

  final FirebaseAnalytics? _analytics;

  // сам пише screen_view на кожен push/pop іменованого маршруту
  List<NavigatorObserver> get observers =>
      _analytics == null ? const [] : [FirebaseAnalyticsObserver(analytics: _analytics)];

  // вкладки не маршрути, тому їх логуємо руками
  Future<void> screen(String name) async => _analytics?.logScreenView(screenName: name, screenClass: 'MainShell');

  Future<void> login() async => _analytics?.logLogin(loginMethod: 'password');

  Future<void> signUp() async => _analytics?.logSignUp(signUpMethod: 'password');

  Future<void> setUser(String? uid) async => _analytics?.setUserId(id: uid);

  Future<void> event(String name, [Map<String, Object>? params]) async =>
      _analytics?.logEvent(name: name, parameters: params);
}
