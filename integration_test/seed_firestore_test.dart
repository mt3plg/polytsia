import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:polytsia/core/data/demo_data.dart';
import 'package:polytsia/core/data/models/models.dart';
import 'package:polytsia/core/data/repositories/data_failure.dart';
import 'package:polytsia/core/data/repositories/firestore/firestore_booking_repository.dart';
import 'package:polytsia/core/data/repositories/firestore/firestore_mappers.dart';
import 'package:polytsia/core/data/repositories/firestore/firestore_notification_repository.dart';
import 'package:polytsia/core/data/repositories/firestore/firestore_profile_repository.dart';
import 'package:polytsia/firebase_options.dart';

import 'test_accounts.dart';

// стартові дані для cloud firestore (лр6). усе пишеться звичайними запитами застосунку,
// від імені тестових акаунтів і з тими самими правилами доступу, що й у роботі:
//   лаборант — категорії, обладнання, рішення по заявках;
//   студенти — власні профілі та бронювання.
// повторний запуск нічого не дублює.
//
// flutter test integration_test/seed_firestore_test.dart -d <simulator>

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  late FirebaseAuth auth;
  late FirebaseFirestore db;
  late FirestoreProfileRepository profiles;
  late FirestoreBookingRepository bookings;

  // вхід, а якщо акаунта ще немає — реєстрація; профіль у users/{uid} оновлюється щоразу
  Future<User> signInAs(TestPerson p) async {
    await auth.signOut();
    User? user;
    for (final pass in testPasswords) {
      try {
        user = (await auth.signInWithEmailAndPassword(email: p.email, password: pass)).user;
        break;
      } on FirebaseAuthException {
        continue;
      }
    }
    if (user == null) {
      user = (await auth.createUserWithEmailAndPassword(email: p.email, password: testPassword)).user!;
      await user.updateDisplayName(p.name);
    }
    final existing = await profiles.load(user.uid);
    await profiles.save(
      user.uid,
      existing.copyWith(
        fullName: p.name,
        email: p.email,
        group: p.group,
        role: existing.createdAt == null ? p.role : null,
      ),
    );
    return user;
  }

  Future<bool> hasBookings(String uid) async =>
      (await db.collection(Collections.bookings).where('userId', isEqualTo: uid).limit(1).get()).docs.isNotEmpty;

  // заявку подає сам користувач (статус «очікує»), далі її веде лаборант
  Future<String?> book(User user, TestPerson p, Booking b) async {
    try {
      final created = await bookings.create(
        Booking(
          id: '',
          equipmentId: b.equipmentId,
          userId: user.uid,
          userName: p.name,
          userGroup: p.group,
          start: b.start,
          end: b.end,
          purpose: b.purpose,
          note: b.note,
          status: BookingStatus.pending,
          createdAt: b.createdAt,
        ),
      );
      return created.id;
    } on BookingConflict {
      // демо-заявки, що перетинаються з уже поданими, у хмарі не подати — як і в застосунку
      return null;
    }
  }

  // шлях заявки до потрібного статусу так, як його проходить лаборант на екрані «Заявки»
  Future<void> drive(String id, Booking target) async {
    final path = switch (target.status) {
      BookingStatus.pending => const <BookingStatus>[],
      BookingStatus.confirmed => const [BookingStatus.confirmed],
      BookingStatus.issued => const [BookingStatus.confirmed, BookingStatus.issued],
      BookingStatus.completed => const [BookingStatus.confirmed, BookingStatus.issued, BookingStatus.completed],
      BookingStatus.rejected => const [BookingStatus.rejected],
      BookingStatus.cancelled => const [BookingStatus.cancelled],
    };
    for (final s in path) {
      await bookings.setStatus(id, s, reason: s == BookingStatus.rejected ? target.rejectReason : null);
    }
  }

  testWidgets('стартові дані firestore', (tester) async {
    await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
    auth = FirebaseAuth.instance;
    db = FirebaseFirestore.instance;
    profiles = FirestoreProfileRepository(db);
    bookings = FirestoreBookingRepository(db);
    final now = DateTime.now();

    // 1. лаборант: категорії та каталог
    await signInAs(labAccount);
    final batch = db.batch();
    for (final c in DemoData.categories) {
      batch.set(db.collection(Collections.categories).doc(c.id), FirestoreMappers.categoryToMap(c));
    }
    await batch.commit();
    for (final e in DemoData.equipment(now)) {
      final ref = db.collection(Collections.equipment).doc(e.id);
      if ((await ref.get()).exists) continue;
      await ref.set({
        ...FirestoreMappers.equipmentToMap(e),
        'bookingRev': 0,
        'createdAt': FieldValue.serverTimestamp(),
      });
    }

    // 2. заявки інших людей
    final pending = <(String, Booking)>[];
    final others = DemoData.othersBookings(now);
    for (final entry in otherAccounts.entries) {
      final user = await signInAs(entry.value);
      if (await hasBookings(user.uid)) continue;
      for (final b in others.where((b) => b.userName == entry.key)) {
        final id = await book(user, entry.value, b);
        if (id != null) pending.add((id, b));
      }
    }

    // 3. бронювання і сповіщення основного тестового студента
    final student = await signInAs(studentAccount);
    final ids = <String, String>{};
    if (!await hasBookings(student.uid)) {
      final appUser = AppUser(uid: student.uid, email: studentAccount.email, displayName: studentAccount.name);
      for (final b in DemoData.bookingsFor(appUser, studentAccount.group, now)) {
        final id = await book(student, studentAccount, b);
        if (id == null) continue;
        ids[b.id] = id;
        // скасувати своє бронювання може сам власник
        if (b.status == BookingStatus.cancelled) {
          await drive(id, b);
        } else {
          pending.add((id, b));
        }
      }
      final notifications = FirestoreNotificationRepository(db);
      for (final n in DemoData.notificationsFor(appUser, now)) {
        await notifications.add(
          AppNotification(
            id: '',
            userId: n.userId,
            kind: n.kind,
            title: n.title,
            body: n.body,
            createdAt: n.createdAt,
            read: n.read,
            bookingId: ids[n.bookingId],
          ),
        );
      }
    }

    // 4. лаборант доводить заявки до потрібних статусів
    await signInAs(labAccount);
    for (final (id, b) in pending) {
      try {
        await drive(id, b);
      } on DataFailure {
        // підтвердження впирається в уже підтверджений час — заявка лишається «очікує»
      }
    }
    final equipment = await db.collection(Collections.equipment).count().get();
    final all = await db.collection(Collections.categories).count().get();
    expect(equipment.count, greaterThanOrEqualTo(DemoData.equipment(now).length));
    expect(all.count, greaterThanOrEqualTo(DemoData.categories.length));
    await auth.signOut();
  });
}
