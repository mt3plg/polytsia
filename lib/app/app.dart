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

class _PolytsiaAppState extends State<PolytsiaApp> with WidgetsBindingObserver {
  final _navigatorKey = GlobalKey<NavigatorState>();
  late final StreamSubscription<AppUser?> _session;
  late String? _uid = widget.authRepository.currentUser?.uid;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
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

  // повернулись у застосунок (наприклад, з пошти після підтвердження) — оновлюємо дані акаунта
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _uid != null) widget.authRepository.refresh();
  }

  // стартовий стек: або вхід, або головна, без екрана входу під головною.
  // flutter run --route /profile/change-password теж працює
  List<Route<dynamic>> _initialRoutes(String requested) {
    final names = _uid == null
        ? [AppRoutes.login, if (requested == AppRoutes.register || requested == AppRoutes.forgotPassword) requested]
        : switch (requested) {
            AppRoutes.catalog || AppRoutes.bookings || AppRoutes.profile => [requested],
            AppRoutes.editProfile => [AppRoutes.profile, AppRoutes.editProfile],
            AppRoutes.changePassword => [AppRoutes.profile, AppRoutes.editProfile, AppRoutes.changePassword],
            _ => [AppRoutes.home],
          };
    return [for (final name in names) AppRoutes.onGenerateRoute(RouteSettings(name: name))!];
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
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
        onGenerateInitialRoutes: _initialRoutes,
        onGenerateRoute: AppRoutes.onGenerateRoute,
      ),
    );
  }
}
