import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/data/models.dart';
import '../core/services/analytics_service.dart';
import '../core/services/auth_repository.dart';
import '../core/services/crash_reporter.dart';
import '../core/theme/app_theme.dart';
import 'routes.dart';

// корінь: роздає сервіси через provider і стежить за сеансом
class PolytsiaApp extends StatefulWidget {
  const PolytsiaApp({
    super.key,
    required this.authRepository,
    this.analytics = const AnalyticsService.disabled(),
    this.crashReporter = const CrashReporter.disabled(),
  });

  final AuthRepository authRepository;
  final AnalyticsService analytics;
  final CrashReporter crashReporter;

  @override
  State<PolytsiaApp> createState() => _PolytsiaAppState();
}

class _PolytsiaAppState extends State<PolytsiaApp> {
  final _navigatorKey = GlobalKey<NavigatorState>();
  late final StreamSubscription<AppUser?> _session;
  late String? _uid = widget.authRepository.currentUser?.uid;

  @override
  void initState() {
    super.initState();
    _tag(_uid);
    _session = widget.authRepository.userChanges().listen((user) {
      final wasSignedIn = _uid != null;
      _uid = user?.uid;
      _tag(_uid);
      // вийшли самі або firebase завершив сеанс — назад на вхід
      if (wasSignedIn && user == null) {
        _navigatorKey.currentState?.pushNamedAndRemoveUntil(AppRoutes.login, (_) => false);
      }
    });
  }

  // щоб у консолі було видно, чиї це події і помилки
  void _tag(String? uid) {
    widget.analytics.setUser(uid);
    widget.crashReporter.setUser(uid);
  }

  @override
  void dispose() {
    _session.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<AuthRepository>.value(value: widget.authRepository),
        Provider<AnalyticsService>.value(value: widget.analytics),
        Provider<CrashReporter>.value(value: widget.crashReporter),
      ],
      child: MaterialApp(
        title: 'Полиця',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        navigatorKey: _navigatorKey,
        navigatorObservers: widget.analytics.observers,
        // відновлення сеансу: firebase пам’ятає користувача між запусками
        initialRoute: _uid == null ? AppRoutes.login : AppRoutes.home,
        onGenerateRoute: AppRoutes.onGenerateRoute,
      ),
    );
  }
}
