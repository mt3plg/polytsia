import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:polytsia/core/data/demo_data.dart';
import 'package:polytsia/core/data/models/models.dart';
import 'package:polytsia/core/data/repositories/booking_repository.dart';
import 'package:polytsia/core/data/repositories/data_failure.dart';
import 'package:polytsia/core/data/repositories/equipment_repository.dart';
import 'package:polytsia/core/data/repositories/notification_repository.dart';
import 'package:polytsia/core/data/repositories/profile_repository.dart';
import 'package:polytsia/core/data/storage/preferences_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers.dart';

Booking draft(DateTime s, DateTime e, {String eq = 'canon-r6', BookingStatus status = BookingStatus.pending}) =>
    Booking(
      id: '',
      equipmentId: eq,
      userId: testUser.uid,
      userName: testUser.name,
      userGroup: 'ПЗ-33',
      start: s,
      end: e,
      status: status,
      createdAt: testNow,
    );

void main() {
  final now = testNow;
  DateTime at(int day, int h, [int m = 0]) => DateTime(now.year, now.month, now.day + day, h, m);

  group('InMemoryBookingRepository', () {
    late InMemoryBookingRepository repo;
    setUp(() => repo = InMemoryBookingRepository(seed: DemoData.othersBookings(now)));

    test('watchAll одразу віддає поточний список і кожну зміну', () async {
      final emitted = <int>[];
      final sub = repo.watchAll().listen((l) => emitted.add(l.length));
      await pumpEventQueue();
      await repo.create(draft(at(5, 9), at(5, 10)));
      await pumpEventQueue();
      expect(emitted, [8, 9]);
      await sub.cancel();
    });

    test('create дає новий id і зберігає', () async {
      final b = await repo.create(draft(at(5, 9), at(5, 10)));
      expect(b.id, isNotEmpty);
      expect(repo.snapshot.where((x) => x.id == b.id), hasLength(1));
    });

    test('перетин з відкритим бронюванням → BookingConflict', () async {
      // o5: canon-r6 післязавтра 08–10
      await expectLater(repo.create(draft(at(2, 9), at(2, 11))), throwsA(isA<BookingConflict>()));
      // стик — можна
      await repo.create(draft(at(2, 12), at(2, 13)));
    });

    test('скасоване не заважає', () async {
      await repo.setStatus('o5', BookingStatus.cancelled);
      await repo.setStatus('o6', BookingStatus.cancelled);
      await repo.create(draft(at(2, 9), at(2, 11)));
    });

    test('кінець раніше початку → DataFailure', () async {
      await expectLater(repo.create(draft(at(5, 10), at(5, 9))), throwsA(isA<DataFailure>()));
    });

    test('update не конфліктує сам із собою, але перевіряє інших', () async {
      final b = await repo.create(draft(at(5, 9), at(5, 10)));
      await repo.update(b.copyWith(end: at(5, 11)));
      expect(repo.snapshot.firstWhere((x) => x.id == b.id).end, at(5, 11));
      await expectLater(repo.update(b.copyWith(start: at(2, 9), end: at(2, 10))), throwsA(isA<BookingConflict>()));
    });

    test('підтвердити заявку, що перетинається з підтвердженим, не можна', () async {
      // o6 (очікує) перетинається з o5 (підтверджено)
      await expectLater(repo.setStatus('o6', BookingStatus.confirmed), throwsA(isA<DataFailure>()));
      // o4 ні з чим не перетинається
      await repo.setStatus('o4', BookingStatus.confirmed);
      expect(repo.snapshot.firstWhere((b) => b.id == 'o4').status, BookingStatus.confirmed);
    });

    test('відмова зберігає причину', () async {
      await repo.setStatus('o7', BookingStatus.rejected, reason: 'Сервіс');
      expect(repo.snapshot.firstWhere((b) => b.id == 'o7').rejectReason, 'Сервіс');
    });

    test('невідомий id → DataFailure', () async {
      await expectLater(repo.setStatus('nope', BookingStatus.cancelled), throwsA(isA<DataFailure>()));
    });

    test('демо-бронювання додаються один раз на користувача', () async {
      final r = InMemoryBookingRepository(demoFor: (u, g) => DemoData.bookingsFor(u, g, now));
      await r.seedDemo(testUser);
      await r.seedDemo(testUser);
      expect(r.snapshot.where((b) => b.userId == testUser.uid), hasLength(6));
    });
  });

  group('InMemoryEquipmentRepository', () {
    late InMemoryEquipmentRepository repo;
    setUp(() => repo = InMemoryEquipmentRepository(seed: DemoData.equipment(now)));

    Equipment sample(String code) => _sample(code);

    test('create, update, delete', () async {
      final created = await repo.create(sample('ДР-0001'));
      var list = await repo.watchAll().first;
      expect(list.any((e) => e.id == created.id), isTrue);

      await repo.update(created.copyWith(name: 'DJI Mini 4'));
      list = await repo.watchAll().first;
      expect(list.firstWhere((e) => e.id == created.id).name, 'DJI Mini 4');

      await repo.delete(created.id);
      list = await repo.watchAll().first;
      expect(list.any((e) => e.id == created.id), isFalse);
    });

    test('інвентарний номер унікальний', () async {
      final existing = DemoData.equipment(now).first.code;
      await expectLater(repo.create(sample(existing)), throwsA(isA<DataFailure>()));
      final other = DemoData.equipment(now)[1];
      await expectLater(repo.update(other.copyWith(code: existing)), throwsA(isA<DataFailure>()));
      // свій же номер — можна
      await repo.update(other.copyWith(name: 'Epson'));
    });

    test('видалення неіснуючого нічого не ламає (як delete у Firestore)', () async {
      await repo.delete('nope');
      expect(await repo.watchAll().first, hasLength(DemoData.equipment(now).length));
    });
  });

  group('InMemoryNotificationRepository', () {
    test('лише свої, прочитати одне й усі', () async {
      final repo = InMemoryNotificationRepository(demoFor: (u) => DemoData.notificationsFor(u, now));
      await repo.seedDemo(testUser);
      var mine = await repo.watchFor(testUser.uid).first;
      expect(mine, isNotEmpty);
      expect(await repo.watchFor('someone-else').first, isEmpty);

      final unread = mine.where((n) => !n.read).toList();
      expect(unread, isNotEmpty);
      await repo.markRead(unread.first.id);
      mine = await repo.watchFor(testUser.uid).first;
      expect(mine.firstWhere((n) => n.id == unread.first.id).read, isTrue);

      await repo.markAllRead(testUser.uid);
      mine = await repo.watchFor(testUser.uid).first;
      expect(mine.every((n) => n.read), isTrue);
    });

    test('нові — зверху', () async {
      final repo = InMemoryNotificationRepository();
      await repo.add(
        AppNotification(id: 'a', userId: 'u', kind: NotificationKind.info, title: 'A', body: '', createdAt: at(0, 8)),
      );
      await repo.add(
        AppNotification(id: 'b', userId: 'u', kind: NotificationKind.info, title: 'B', body: '', createdAt: at(0, 9)),
      );
      expect((await repo.watchFor('u').first).map((n) => n.id), ['b', 'a']);
    });
  });

  group('LocalProfileRepository (SharedPreferences)', () {
    test('порожній профіль за замовчуванням, збереження переживає «перезапуск»', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final repo = LocalProfileRepository(prefs);
      expect(await repo.load('u1'), const UserProfile());

      const p = UserProfile(phone: '+380672140331', group: 'ПЗ-33', role: UserRole.teacher);
      await repo.save('u1', p);
      expect(prefs.getString('profile.u1'), contains('"role":"teacher"'));
      // новий екземпляр поверх того самого сховища
      expect(await LocalProfileRepository(prefs).load('u1'), p);
      // інший користувач не бачить чужого
      expect(await repo.load('u2'), const UserProfile());
    });

    test('watch віддає поточне значення і кожне збереження', () async {
      SharedPreferences.setMockInitialValues({});
      final repo = LocalProfileRepository(await SharedPreferences.getInstance());
      final seen = <String>[];
      final sub = repo.watch('u1').listen((p) => seen.add(p.group));
      await pumpEventQueue();
      await repo.save('u1', const UserProfile(group: 'ПЗ-31'));
      await repo.save('u2', const UserProfile(group: 'чуже'));
      await repo.save('u1', const UserProfile(group: 'ПЗ-32'));
      await pumpEventQueue();
      expect(seen, ['', 'ПЗ-31', 'ПЗ-32']);
      await sub.cancel();
    });

    test('зіпсований json не валить застосунок', () async {
      SharedPreferences.setMockInitialValues({'profile.u1': '{не json'});
      final repo = LocalProfileRepository(await SharedPreferences.getInstance());
      expect(await repo.load('u1'), const UserProfile());
    });
  });

  group('PreferencesStore', () {
    late PreferencesStore store;
    late SharedPreferences prefs;
    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
      store = PreferencesStore(prefs);
    });

    test('значення за замовчуванням', () {
      expect(store.lastEmail, isNull);
      expect(store.catalogSort, CatalogSort.name);
      expect(store.onlyAvailable, isFalse);
      expect(store.favorites('u'), isEmpty);
      expect(store.pushEnabled('u'), isTrue);
      expect(store.remindByDefault('u'), isTrue);
    });

    test('запис і читання під очікуваними ключами', () async {
      await store.setLastEmail('  a@example.com ');
      await store.setCatalogSort(CatalogSort.freeFirst);
      await store.setOnlyAvailable(true);
      await store.setFavorites('u', {'canon-r6', 'sony-a7'});
      await store.setPushEnabled('u', false);
      await store.setRemindByDefault('u', false);

      expect(prefs.getString('auth.last_email'), 'a@example.com');
      expect(prefs.getString('catalog.sort'), 'freeFirst');
      expect(prefs.getBool('catalog.only_available'), isTrue);
      expect(prefs.getStringList('favorites.u'), unorderedEquals(['canon-r6', 'sony-a7']));
      expect(prefs.getBool('notifications.push.u'), isFalse);
      expect(prefs.getBool('bookings.remind.u'), isFalse);

      final reopened = PreferencesStore(prefs);
      expect(reopened.catalogSort, CatalogSort.freeFirst);
      expect(reopened.favorites('u'), {'canon-r6', 'sony-a7'});
      expect(reopened.favorites('other'), isEmpty);
    });

    test('невідоме сортування в сховищі → за назвою', () async {
      await prefs.setString('catalog.sort', 'random');
      expect(store.catalogSort, CatalogSort.name);
    });

    test('forget прибирає дані користувача', () async {
      await store.setFavorites('u', {'x'});
      await store.setPushEnabled('u', false);
      await store.forget('u');
      expect(store.favorites('u'), isEmpty);
      expect(store.pushEnabled('u'), isTrue);
    });
  });
}

// заготовка нової речі для тестів репозиторію
Equipment _sample(String code) => Equipment(
  id: '',
  name: 'DJI Mini',
  category: 'Дрон',
  code: code,
  illustration: 'camera',
  background: const Color(0xFFDDE6EE),
  room: 'ауд. 214',
);
