import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_storage_mocks/firebase_storage_mocks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:polytsia/core/data/demo_data.dart';
import 'package:polytsia/core/data/models/models.dart';
import 'package:polytsia/core/data/repositories/data_failure.dart';
import 'package:polytsia/core/data/repositories/firestore/firestore_booking_repository.dart';
import 'package:polytsia/core/data/repositories/firestore/firestore_category_repository.dart';
import 'package:polytsia/core/data/repositories/firestore/firestore_equipment_repository.dart';
import 'package:polytsia/core/data/repositories/firestore/firestore_mappers.dart';
import 'package:polytsia/core/data/repositories/firestore/firestore_notification_repository.dart';
import 'package:polytsia/core/data/repositories/firestore/firestore_profile_repository.dart';
import 'package:polytsia/core/data/repositories/media_repository.dart';
import 'package:polytsia/core/services/photo_processing.dart';

import '../helpers.dart';

// репозиторії лр6 на імітації firestore і storage: ті самі запити, транзакції й пакети записів,
// що й у хмарі, але без мережі
void main() {
  final now = testNow;
  DateTime at(int day, int h) => DateTime(now.year, now.month, now.day + day, h);

  late FakeFirebaseFirestore db;
  late FirestoreEquipmentRepository equipment;
  late FirestoreBookingRepository bookings;

  setUp(() {
    db = FakeFirebaseFirestore();
    equipment = FirestoreEquipmentRepository(db);
    bookings = FirestoreBookingRepository(db);
  });

  Equipment item(String id) => DemoData.equipment(now).firstWhere((e) => e.id == id);

  Booking draft({String equipmentId = 'canon-r6', required DateTime start, required DateTime end}) => Booking(
    id: '',
    equipmentId: equipmentId,
    userId: 'u1',
    userName: 'Олена Коваленко',
    userGroup: 'ПЗ-31',
    start: start,
    end: end,
    purpose: 'Курсовий проєкт',
    status: BookingStatus.pending,
    createdAt: now,
  );

  group('equipment', () {
    test('документ має поля з таблиці об’єктів даних, модель читається назад', () async {
      const photo = MediaFile(
        path: 'equipment/canon-r6/1.jpg',
        url: 'https://example.com/1.jpg',
        thumbPath: 'equipment/canon-r6/1_thumb.jpg',
        thumbUrl: 'https://example.com/1_thumb.jpg',
        size: 2048,
      );
      final source = item('canon-r6').copyWith(photos: const [photo]);
      await equipment.create(source);

      final doc = (await db.collection(Collections.equipment).doc('canon-r6').get()).data()!;
      expect(doc['name'], 'Canon EOS R6');
      expect(doc['code'], 'ФТ-0142');
      expect(doc['responsible'], DemoData.labAssistant);
      expect(doc['requiresApproval'], source.requiresApproval);
      expect(doc['state'], 'available');
      expect(doc['bookingRev'], 0);
      expect((doc['photos'] as List).single, photo.toMap());

      final back = (await equipment.watchAll().first).single;
      expect(back.name, source.name);
      expect(back.photos, [photo]);
      expect(back.kit, source.kit);
      expect(back.maxDays, source.maxDays);
    });

    test('інвентарний номер унікальний', () async {
      await equipment.create(item('canon-r6'));
      final copy = item('sony-a7').copyWith(id: equipment.newId(), code: 'ФТ-0142');
      expect(() => equipment.create(copy), throwsA(isA<DataFailure>()));
    });

    test('оновлення і видалення', () async {
      await equipment.create(item('dell-xps'));
      await equipment.update(item('dell-xps').copyWith(state: EquipmentState.service, serviceUntil: () => at(3, 0)));
      final updated = (await equipment.watchAll().first).single;
      expect(updated.state, EquipmentState.service);
      expect(updated.serviceUntil, at(3, 0));
      await equipment.delete('dell-xps');
      expect(await equipment.watchAll().first, isEmpty);
    });
  });

  group('categories', () {
    test('нова категорія стає в кінець за полем order', () async {
      final categories = FirestoreCategoryRepository(db);
      for (final c in DemoData.categories) {
        await db.collection(Collections.categories).doc(c.id).set(FirestoreMappers.categoryToMap(c));
      }
      final created = await categories.create(name: ' Дрон ', icon: 'camera');
      expect(created.order, DemoData.categories.length + 1);
      // окремий екземпляр: імітація firestore запам’ятовує сортування запиту на спільному посиланні
      final all = await FirestoreCategoryRepository(db).watchAll().first;
      expect(all.first.name, DemoData.categories.first.name);
      expect(all.last.name, 'Дрон');
    });
  });

  group('bookings', () {
    setUp(() => equipment.create(item('canon-r6')));

    test('створення в транзакції збільшує bookingRev речі', () async {
      final created = await bookings.create(draft(start: at(1, 10), end: at(1, 14)));
      expect(created.id, isNotEmpty);
      final doc = (await db.collection(Collections.bookings).doc(created.id).get()).data()!;
      expect(doc['equipmentId'], 'canon-r6');
      expect(doc['status'], 'pending');
      expect(doc['start'], Timestamp.fromDate(at(1, 10)));
      final eq = (await db.collection(Collections.equipment).doc('canon-r6').get()).data()!;
      expect(eq['bookingRev'], 1);
    });

    test('перетин з відкритим бронюванням → конфлікт, сусідній інтервал — можна', () async {
      await bookings.create(draft(start: at(1, 10), end: at(1, 14)));
      expect(() => bookings.create(draft(start: at(1, 13), end: at(1, 16))), throwsA(isA<BookingConflict>()));
      await bookings.create(draft(start: at(1, 14), end: at(1, 16)));
      expect(await bookings.watchAll().first, hasLength(2));
    });

    test('скасоване бронювання час не тримає', () async {
      final first = await bookings.create(draft(start: at(2, 10), end: at(2, 12)));
      await bookings.setStatus(first.id, BookingStatus.cancelled);
      await bookings.create(draft(start: at(2, 10), end: at(2, 12)));
    });

    test('рішення лаборанта: відхилення з причиною, видача фіксує дату', () async {
      final a = await bookings.create(draft(start: at(1, 10), end: at(1, 12)));
      final b = await bookings.create(draft(start: at(3, 10), end: at(3, 12)));
      await bookings.setStatus(a.id, BookingStatus.rejected, reason: 'Обладнання на сервісі');
      await bookings.setStatus(b.id, BookingStatus.confirmed);
      await bookings.setStatus(b.id, BookingStatus.issued);
      final all = {for (final x in await bookings.watchAll().first) x.id: x};
      expect(all[a.id]!.status, BookingStatus.rejected);
      expect(all[a.id]!.rejectReason, 'Обладнання на сервісі');
      expect(all[b.id]!.status, BookingStatus.issued);
      expect(all[b.id]!.issuedAt, isNotNull);
    });

    test('бронювання неіснуючої речі не створюється', () async {
      expect(
        () => bookings.create(draft(equipmentId: 'missing', start: at(1, 10), end: at(1, 12))),
        throwsA(isA<DataFailure>()),
      );
    });
  });

  group('notifications', () {
    test('кожен бачить свої, «усі прочитані» — пакетом', () async {
      final repo = FirestoreNotificationRepository(db);
      AppNotification n(String id, String uid, int minutes) => AppNotification(
        id: id,
        userId: uid,
        kind: NotificationKind.confirmed,
        title: 'Заявку підтверджено',
        body: 'Canon EOS R6',
        createdAt: now.subtract(Duration(minutes: minutes)),
      );
      await repo.add(n('a', 'u1', 30));
      await repo.add(n('b', 'u1', 5));
      await repo.add(n('c', 'u2', 1));
      final mine = await repo.watchFor('u1').first;
      expect(mine.map((x) => x.id), ['b', 'a']);
      await repo.markAllRead('u1');
      expect((await repo.watchFor('u1').first).every((x) => x.read), isTrue);
      expect((await repo.watchFor('u2').first).single.read, isFalse);
    });
  });

  group('users', () {
    test('профіль: запис з датою реєстрації, читання, видалення', () async {
      final repo = FirestoreProfileRepository(db);
      const profile = UserProfile(
        fullName: 'Олена Коваленко',
        email: 'o.kovalenko@example.com',
        phone: '+380671112233',
        group: 'ПЗ-31',
        role: UserRole.teacher,
        pushEnabled: false,
      );
      await repo.save('u1', profile);
      final doc = (await db.collection(Collections.users).doc('u1').get()).data()!;
      expect(doc['role'], 'teacher');
      expect(doc['createdAt'], isNotNull);
      final back = await repo.load('u1');
      expect(back.fullName, profile.fullName);
      expect(back.pushEnabled, isFalse);
      expect(back.createdAt, isNotNull);
      await repo.delete('u1');
      expect(await repo.load('u1'), const UserProfile());
    });
  });

  group('storage', () {
    late Directory dir;

    setUp(() => dir = Directory.systemTemp.createTempSync('polytsia_photo'));
    tearDown(() => dir.deleteSync(recursive: true));

    test('фото стискається, мініатюра 400 px, обидва файли у вказаній теці', () async {
      final big = img.Image(width: 3000, height: 2000);
      img.fill(big, color: img.ColorRgb8(200, 80, 40));
      final file = File('${dir.path}/big.png')..writeAsBytesSync(img.encodePng(big));

      final storage = MockFirebaseStorage();
      final repo = FirebaseMediaRepository(storage);
      final media = await repo.uploadPhoto(file.path, folder: 'equipment/canon-r6');
      expect(media.path, startsWith('equipment/canon-r6/'));
      expect(media.thumbPath, endsWith('_thumb.jpg'));
      expect(media.url, isNotEmpty);
      expect(media.contentType, 'image/jpeg');

      final full = img.decodeJpg((await storage.ref(media.path).getData())!)!;
      final thumb = img.decodeJpg((await storage.ref(media.thumbPath).getData())!)!;
      expect(full.width, PhotoProcessing.maxSide);
      expect(full.height, 1067);
      expect(thumb.width, PhotoProcessing.thumbSide);

      await repo.delete(media);
    });

    test('не зображення → зрозуміла помилка', () async {
      final file = File('${dir.path}/note.jpg')..writeAsStringSync('not a photo');
      expect(
        () => FirebaseMediaRepository(MockFirebaseStorage()).uploadPhoto(file.path, folder: 'users/u1'),
        throwsA(isA<DataFailure>()),
      );
    });
  });
}
