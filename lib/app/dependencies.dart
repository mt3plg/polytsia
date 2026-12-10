import 'package:shared_preferences/shared_preferences.dart';

import '../core/data/demo_data.dart';
import '../core/data/repositories/auth_repository.dart';
import '../core/data/repositories/booking_repository.dart';
import '../core/data/repositories/equipment_repository.dart';
import '../core/data/repositories/notification_repository.dart';
import '../core/data/repositories/profile_repository.dart';
import '../core/data/storage/preferences_store.dart';
import '../core/services/analytics_service.dart';
import '../core/services/clock.dart';
import '../core/services/crash_reporter.dart';

// усе, від чого залежать блоки й екрани. створюється один раз у main (або в тесті)
class AppDependencies {
  const AppDependencies({
    required this.auth,
    required this.equipment,
    required this.bookings,
    required this.notifications,
    required this.profiles,
    required this.preferences,
    this.analytics = const AnalyticsService.disabled(),
    this.crashReporter = const CrashReporter.disabled(),
    this.clock = const Clock(),
  });

  // каталог, бронювання і сповіщення — захардкоджені в пам’яті, профіль і налаштування — на пристрої
  factory AppDependencies.demo({
    required AuthRepository auth,
    required SharedPreferences prefs,
    AnalyticsService analytics = const AnalyticsService.disabled(),
    CrashReporter crashReporter = const CrashReporter.disabled(),
    Clock clock = const Clock(),
    Duration latency = Duration.zero,
  }) {
    final now = clock.now();
    return AppDependencies(
      auth: auth,
      equipment: InMemoryEquipmentRepository(seed: DemoData.equipment(now), latency: latency),
      bookings: InMemoryBookingRepository(
        seed: DemoData.othersBookings(now),
        demoFor: (user, group) => DemoData.bookingsFor(user, group, clock.now()),
        latency: latency,
      ),
      notifications: InMemoryNotificationRepository(demoFor: (user) => DemoData.notificationsFor(user, clock.now())),
      profiles: LocalProfileRepository(prefs),
      preferences: PreferencesStore(prefs),
      analytics: analytics,
      crashReporter: crashReporter,
      clock: clock,
    );
  }

  final AuthRepository auth;
  final EquipmentRepository equipment;
  final BookingRepository bookings;
  final NotificationRepository notifications;
  final ProfileRepository profiles;
  final PreferencesStore preferences;
  final AnalyticsService analytics;
  final CrashReporter crashReporter;
  final Clock clock;
}
