import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../core/data/repositories/auth_repository.dart';
import '../core/data/repositories/booking_repository.dart';
import '../core/data/repositories/category_repository.dart';
import '../core/data/repositories/equipment_repository.dart';
import '../core/data/repositories/media_repository.dart';
import '../core/data/repositories/notification_repository.dart';
import '../core/data/repositories/profile_repository.dart';
import '../core/data/storage/preferences_store.dart';
import '../core/services/analytics_service.dart';
import '../core/services/clock.dart';
import '../core/services/code_scanner.dart';
import '../core/services/crash_reporter.dart';
import '../core/services/photo_source.dart';
import '../core/theme/app_theme.dart';
import '../core/widgets/notice.dart';
import '../features/auth/bloc/auth_bloc.dart';
import '../features/bookings/bloc/bookings_bloc.dart';
import '../features/catalog/bloc/catalog_bloc.dart';
import '../features/catalog/bloc/favorites_cubit.dart';
import '../features/notifications/bloc/notifications_bloc.dart';
import '../features/profile/bloc/profile_bloc.dart';
import 'dependencies.dart';
import 'environment.dart';
import 'routes.dart';

// корінь: репозиторії через RepositoryProvider, спільний стан — через BlocProvider
class PolytsiaApp extends StatefulWidget {
  const PolytsiaApp({super.key, required this.deps, this.environment = AppEnvironment.prod});

  final AppDependencies deps;

  // dev або prod (flutter run --flavor ...)
  final AppEnvironment environment;

  @override
  State<PolytsiaApp> createState() => _PolytsiaAppState();
}

class _PolytsiaAppState extends State<PolytsiaApp> with WidgetsBindingObserver {
  final _navigatorKey = GlobalKey<NavigatorState>();
  final _blocsKey = GlobalKey();
  final _messengerKey = GlobalKey<ScaffoldMessengerState>();

  AppDependencies get deps => widget.deps;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _tag(deps.auth.currentUser?.uid);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // щоб у консолі firebase було видно, чиї це події і помилки
  void _tag(String? uid) {
    deps.analytics.setUser(uid);
    deps.crashReporter.setUser(uid);
  }

  // повернулись у застосунок: свіжі дані акаунта (наприклад, підтверджена пошта) і перерахунок «зараз»
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    if (deps.auth.currentUser != null) deps.auth.refresh();
    final ctx = _blocsKey.currentContext;
    if (ctx == null) return;
    ctx.read<CatalogBloc>().add(const CatalogClockTicked());
    ctx.read<BookingsBloc>().add(const BookingsClockTicked());
  }

  // змінився акаунт: кожен блок з «моїми» даними перемикається на нового користувача або очищається
  void _onSessionChanged(BuildContext context, AuthState state) {
    final user = state.user;
    _tag(user?.uid);
    context.read<ProfileBloc>().add(ProfileUserChanged(user));
    context.read<BookingsBloc>().add(BookingsUserChanged(user));
    context.read<NotificationsBloc>().add(NotificationsUserChanged(user));
    context.read<FavoritesCubit>().userChanged(user?.uid);
    // firestore обриває підписку, щойно користувач виходить (правила пускають лише після входу),
    // тож після входу каталог підписується заново
    if (user != null) context.read<CatalogBloc>().add(const CatalogSubscriptionRequested());
    // вийшли самі або firebase завершив сеанс — назад на вхід
    if (!state.isSignedIn) _navigatorKey.currentState?.pushNamedAndRemoveUntil(AppRoutes.login, (_) => false);
  }

  // стартовий стек: або вхід, або головна, без екрана входу під головною.
  // flutter run --route /profile/change-password теж працює
  List<Route<dynamic>> _initialRoutes(String requested) {
    final signedIn = deps.auth.currentUser != null;
    final names = !signedIn
        ? [AppRoutes.login, if (requested == AppRoutes.register || requested == AppRoutes.forgotPassword) requested]
        : switch (requested) {
            AppRoutes.catalog || AppRoutes.bookings || AppRoutes.profile => [requested],
            AppRoutes.notifications => [AppRoutes.home, requested],
            AppRoutes.editProfile => [AppRoutes.profile, AppRoutes.editProfile],
            AppRoutes.changePassword => [AppRoutes.profile, AppRoutes.editProfile, AppRoutes.changePassword],
            AppRoutes.adminEquipment || AppRoutes.adminRequests => [AppRoutes.profile, requested],
            _ => [AppRoutes.home],
          };
    return [for (final name in names) AppRoutes.onGenerateRoute(RouteSettings(name: name))!];
  }

  @override
  Widget build(BuildContext context) {
    final user = deps.auth.currentUser;
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider<AppEnvironment>.value(value: widget.environment),
        RepositoryProvider<AuthRepository>.value(value: deps.auth),
        RepositoryProvider<EquipmentRepository>.value(value: deps.equipment),
        RepositoryProvider<CategoryRepository>.value(value: deps.categories),
        RepositoryProvider<BookingRepository>.value(value: deps.bookings),
        RepositoryProvider<NotificationRepository>.value(value: deps.notifications),
        RepositoryProvider<ProfileRepository>.value(value: deps.profiles),
        RepositoryProvider<MediaRepository>.value(value: deps.media),
        RepositoryProvider<PhotoSource>.value(value: deps.photoSource),
        RepositoryProvider<CodeScanner>.value(value: deps.scanner),
        RepositoryProvider<PreferencesStore>.value(value: deps.preferences),
        RepositoryProvider<AnalyticsService>.value(value: deps.analytics),
        RepositoryProvider<CrashReporter>.value(value: deps.crashReporter),
        RepositoryProvider<Clock>.value(value: deps.clock),
      ],
      child: MultiBlocProvider(
        providers: [
          BlocProvider(create: (_) => AuthBloc(deps.auth)..add(const AuthSubscriptionRequested())),
          BlocProvider(
            create: (_) => ProfileBloc(
              authRepository: deps.auth,
              profileRepository: deps.profiles,
              mediaRepository: deps.media,
              analytics: deps.analytics,
            )..add(ProfileUserChanged(user)),
          ),
          BlocProvider(
            create: (_) => CatalogBloc(
              equipmentRepository: deps.equipment,
              bookingRepository: deps.bookings,
              categoryRepository: deps.categories,
              preferences: deps.preferences,
              clock: deps.clock,
            )..add(const CatalogSubscriptionRequested()),
          ),
          BlocProvider(
            create: (_) => BookingsBloc(
              bookingRepository: deps.bookings,
              equipmentRepository: deps.equipment,
              clock: deps.clock,
              analytics: deps.analytics,
            )..add(BookingsUserChanged(user)),
          ),
          BlocProvider(
            create: (_) =>
                NotificationsBloc(repository: deps.notifications, profiles: deps.profiles, clock: deps.clock)
                  ..add(NotificationsUserChanged(user)),
          ),
          BlocProvider(create: (_) => FavoritesCubit(deps.preferences)..userChanged(user?.uid)),
        ],
        child: MultiBlocListener(
          key: _blocsKey,
          listeners: [
            BlocListener<AuthBloc, AuthState>(
              // лише вхід, вихід чи інший акаунт; нове ім’я того самого користувача сюди не потрапляє
              listenWhen: (prev, next) => prev.user?.uid != next.user?.uid,
              listener: _onSessionChanged,
            ),
            // той самий акаунт отримав ім’я (реєстрація) — BookingsBloc перепідписується з ним
            BlocListener<AuthBloc, AuthState>(
              listenWhen: (prev, next) =>
                  next.user != null &&
                  prev.user?.uid == next.user?.uid &&
                  prev.user?.displayName != next.user?.displayName,
              listener: (context, state) => context.read<BookingsBloc>().add(BookingsUserChanged(state.user)),
            ),
            // результат скасування чи продовження показуємо, хоч з якого екрана його запустили
            BlocListener<BookingsBloc, BookingsState>(
              listenWhen: (prev, next) => next.notice != null && prev.notice != next.notice,
              listener: (_, state) =>
                  showNoticeOn(_messengerKey.currentState, state.notice!.text, error: state.notice!.error),
            ),
          ],
          child: MaterialApp(
            title: widget.environment.title,
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light(),
            navigatorKey: _navigatorKey,
            scaffoldMessengerKey: _messengerKey,
            navigatorObservers: deps.analytics.observers,
            // відновлення сеансу: firebase пам’ятає користувача між запусками
            onGenerateInitialRoutes: _initialRoutes,
            onGenerateRoute: AppRoutes.onGenerateRoute,
          ),
        ),
      ),
    );
  }
}
