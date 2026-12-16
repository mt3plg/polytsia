import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/data/demo_data.dart';
import '../core/data/repositories/auth_repository.dart';
import '../core/data/repositories/booking_repository.dart';
import '../core/data/repositories/category_repository.dart';
import '../core/data/repositories/equipment_repository.dart';
import '../core/data/repositories/firestore/firestore_booking_repository.dart';
import '../core/data/repositories/firestore/firestore_category_repository.dart';
import '../core/data/repositories/firestore/firestore_equipment_repository.dart';
import '../core/data/repositories/firestore/firestore_notification_repository.dart';
import '../core/data/repositories/firestore/firestore_profile_repository.dart';
import '../core/data/repositories/media_repository.dart';
import '../core/data/repositories/notification_repository.dart';
import '../core/data/repositories/profile_repository.dart';
import '../core/data/storage/preferences_store.dart';
import '../core/services/analytics_service.dart';
import '../core/services/clock.dart';
import '../core/services/code_scanner.dart';
import '../core/services/crash_reporter.dart';
import '../core/services/photo_source.dart';

// усе, від чого залежать блоки й екрани. створюється один раз у main (або в тесті)
class AppDependencies {
  const AppDependencies({
    required this.auth,
    required this.equipment,
    required this.categories,
    required this.bookings,
    required this.notifications,
    required this.profiles,
    required this.media,
    required this.photoSource,
    this.scanner = const CameraCodeScanner(),
    required this.preferences,
    this.analytics = const AnalyticsService.disabled(),
    this.crashReporter = const CrashReporter.disabled(),
    this.clock = const Clock(),
  });

  // робоча конфігурація (лр6): дані в cloud firestore, фото у firebase storage,
  // налаштування цього пристрою — у shared_preferences
  factory AppDependencies.firebase({
    required AuthRepository auth,
    required SharedPreferences prefs,
    FirebaseFirestore? firestore,
    FirebaseStorage? storage,
    PhotoSource? photoSource,
    AnalyticsService analytics = const AnalyticsService.disabled(),
    CrashReporter crashReporter = const CrashReporter.disabled(),
    Clock clock = const Clock(),
  }) {
    final db = firestore ?? FirebaseFirestore.instance;
    return AppDependencies(
      auth: auth,
      equipment: FirestoreEquipmentRepository(db),
      categories: FirestoreCategoryRepository(db),
      bookings: FirestoreBookingRepository(db),
      notifications: FirestoreNotificationRepository(db),
      profiles: FirestoreProfileRepository(db),
      media: FirebaseMediaRepository(storage ?? FirebaseStorage.instance),
      photoSource: photoSource ?? ImagePickerPhotoSource(),
      preferences: PreferencesStore(prefs),
      analytics: analytics,
      crashReporter: crashReporter,
      clock: clock,
    );
  }

  // для тестів: усе в пам’яті, профіль — у shared_preferences, фото — з підміненого джерела
  factory AppDependencies.demo({
    required AuthRepository auth,
    required SharedPreferences prefs,
    AnalyticsService analytics = const AnalyticsService.disabled(),
    CrashReporter crashReporter = const CrashReporter.disabled(),
    Clock clock = const Clock(),
    Duration latency = Duration.zero,
    MediaRepository? media,
    PhotoSource? photoSource,
    CodeScanner scanner = const NoCameraScanner(),
  }) {
    final now = clock.now();
    return AppDependencies(
      auth: auth,
      equipment: InMemoryEquipmentRepository(seed: DemoData.equipment(now), latency: latency),
      categories: InMemoryCategoryRepository(seed: DemoData.categories),
      bookings: InMemoryBookingRepository(
        seed: DemoData.othersBookings(now),
        demoFor: (user, group) => DemoData.bookingsFor(user, group, clock.now()),
        latency: latency,
      ),
      notifications: InMemoryNotificationRepository(demoFor: (user) => DemoData.notificationsFor(user, clock.now())),
      profiles: LocalProfileRepository(prefs),
      media: media ?? InMemoryMediaRepository(),
      photoSource: photoSource ?? const NoPhotoSource(),
      scanner: scanner,
      preferences: PreferencesStore(prefs),
      analytics: analytics,
      crashReporter: crashReporter,
      clock: clock,
    );
  }

  final AuthRepository auth;
  final EquipmentRepository equipment;
  final CategoryRepository categories;
  final BookingRepository bookings;
  final NotificationRepository notifications;
  final ProfileRepository profiles;
  final MediaRepository media;
  final PhotoSource photoSource;
  final CodeScanner scanner;
  final PreferencesStore preferences;
  final AnalyticsService analytics;
  final CrashReporter crashReporter;
  final Clock clock;
}
