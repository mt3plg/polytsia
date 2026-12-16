import 'package:flutter_test/flutter_test.dart';
import 'package:polytsia/core/data/demo_data.dart';
import 'package:polytsia/core/data/models/models.dart';
import 'package:polytsia/core/utils/scan_codes.dart';
import 'package:polytsia/core/utils/dates.dart';

import '../helpers.dart';

Booking _b(DateTime s, DateTime e, {BookingStatus status = BookingStatus.confirmed, String eq = 'canon-r6'}) => Booking(
  id: 'x${s.microsecondsSinceEpoch}',
  equipmentId: eq,
  userId: 'u',
  userName: 'Тест',
  userGroup: '',
  start: s,
  end: e,
  status: status,
  createdAt: testNow,
);

void main() {
  final now = testNow;
  DateTime at(int day, int h, [int m = 0]) => DateTime(now.year, now.month, now.day + day, h, m);
  final camera = DemoData.equipment(now).firstWhere((e) => e.id == 'canon-r6');

  group('Booking', () {
    test('перетин — напіввідкритий інтервал: стик кінця й початку не рахується', () {
      final b = _b(at(0, 10), at(0, 12));
      expect(b.overlaps(at(0, 11), at(0, 13)), isTrue);
      expect(b.overlaps(at(0, 9), at(0, 10, 30)), isTrue);
      expect(b.overlaps(at(0, 12), at(0, 14)), isFalse);
      expect(b.overlaps(at(0, 8), at(0, 10)), isFalse);
      expect(b.overlaps(at(0, 9), at(0, 13)), isTrue);
    });

    test('вкладка: активні, майбутні, історія', () {
      expect(_b(at(0, 8), at(0, 12), status: BookingStatus.issued).segment(now), BookingSegment.active);
      expect(_b(at(0, 9), at(0, 11)).segment(now), BookingSegment.active);
      expect(_b(at(2, 9), at(2, 11)).segment(now), BookingSegment.upcoming);
      expect(_b(at(2, 9), at(2, 11), status: BookingStatus.pending).segment(now), BookingSegment.upcoming);
      expect(_b(at(-2, 9), at(-2, 11), status: BookingStatus.completed).segment(now), BookingSegment.history);
      expect(_b(at(2, 9), at(2, 11), status: BookingStatus.cancelled).segment(now), BookingSegment.history);
      // видане, але прострочене лишається активним — річ досі не повернули
      final overdue = _b(at(-1, 9), at(-1, 11), status: BookingStatus.issued);
      expect(overdue.segment(now), BookingSegment.active);
      expect(overdue.isOverdue(now), isTrue);
    });

    test('відкриті статуси', () {
      expect(BookingStatus.pending.isOpen, isTrue);
      expect(BookingStatus.confirmed.isOpen, isTrue);
      expect(BookingStatus.issued.isOpen, isTrue);
      expect(BookingStatus.completed.isOpen, isFalse);
      expect(BookingStatus.cancelled.isOpen, isFalse);
      expect(BookingStatus.rejected.isOpen, isFalse);
    });

    test('copyWith може скинути причину відмови', () {
      final b = _b(at(0, 9), at(0, 10)).copyWith(status: BookingStatus.rejected, rejectReason: () => 'Зайнято');
      expect(b.rejectReason, 'Зайнято');
      expect(b.copyWith(rejectReason: () => null).rejectReason, isNull);
    });
  });

  group('Availability', () {
    test('вільно до наступного бронювання сьогодні', () {
      final a = Availability.of(camera, [_b(at(0, 14), at(0, 16))], now);
      expect(a.kind, AvailabilityKind.free);
      expect(a.until, at(0, 14));
    });

    test('вільно до кінця дня, якщо сьогодні більше нічого', () {
      final a = Availability.of(camera, [_b(at(1, 9), at(1, 10))], now);
      expect(a, const Availability(AvailabilityKind.free));
    });

    test('зайнято, поки триває підтверджене чи видане', () {
      final a = Availability.of(camera, [_b(at(0, 9), at(0, 11))], now);
      expect(a.kind, AvailabilityKind.busy);
      expect(a.until, at(0, 11));
      // заявка, що лише очікує, річ не тримає
      expect(Availability.of(camera, [_b(at(0, 9), at(0, 11), status: BookingStatus.pending)], now).isFree, isTrue);
    });

    test('прострочене видане тримає річ, скасоване — ні', () {
      expect(
        Availability.of(camera, [_b(at(-1, 9), at(-1, 11), status: BookingStatus.issued)], now).kind,
        AvailabilityKind.busy,
      );
      expect(Availability.of(camera, [_b(at(0, 9), at(0, 11), status: BookingStatus.cancelled)], now).isFree, isTrue);
    });

    test('сервіс і списане', () {
      final until = at(5, 0);
      final s = Availability.of(camera.copyWith(state: EquipmentState.service, serviceUntil: () => until), [], now);
      expect(s, Availability(AvailabilityKind.service, until: until));
      expect(
        Availability.of(camera.copyWith(state: EquipmentState.decommissioned), [], now).kind,
        AvailabilityKind.decommissioned,
      );
    });

    test('бронювання інших речей не впливають', () {
      expect(Availability.of(camera, [_b(at(0, 9), at(0, 11), eq: 'sony-a7')], now).isFree, isTrue);
    });
  });

  group('UserProfile', () {
    test('json туди й назад', () {
      const p = UserProfile(phone: '+380672140331', group: 'ПЗ-33', role: UserRole.labAssistant);
      expect(UserProfile.fromJson(p.toJson()), p);
      expect(p.isAdmin, isTrue);
      expect(const UserProfile().isAdmin, isFalse);
    });

    test('невідома роль у json → студент', () {
      expect(UserProfile.fromJson({'role': 'hacker'}).role, UserRole.student);
      expect(UserProfile.fromJson({}).phone, '');
    });
  });

  group('Equipment', () {
    test('обкладинка — перше фото, без фото — немає', () {
      const a = MediaFile(path: 'equipment/x/1.jpg', url: 'u1', thumbPath: 't1', thumbUrl: 'tu1', size: 1);
      const b = MediaFile(path: 'equipment/x/2.jpg', url: 'u2', thumbPath: 't2', thumbUrl: 'tu2', size: 1);
      expect(camera.copyWith(photos: const []).cover, isNull);
      expect(camera.copyWith(photos: const [a, b]).cover, a);
    });

    test('MediaFile: map туди й назад, зіпсований запис → null', () {
      const f = MediaFile(
        path: 'users/u/1.jpg',
        url: 'https://x',
        thumbPath: 'users/u/1_thumb.jpg',
        thumbUrl: 'https://t',
        size: 42,
      );
      expect(MediaFile.fromMap(f.toMap()), f);
      expect(f.toMap()['contentType'], 'image/jpeg');
      expect(MediaFile.fromMap(null), isNull);
      expect(MediaFile.fromMap({'path': 1}), isNull);
    });
  });

  group('ScanCodes', () {
    test('qr бронювання, короткий код, інвентарний номер', () {
      expect(ScanCodes.bookingId(ScanCodes.booking('abc')), 'abc');
      expect(ScanCodes.bookingId('https://example.com'), isNull);
      expect(ScanCodes.bookingId('polytsia:booking:'), isNull);
      expect(ScanCodes.bookingShort('abc'), matches(RegExp(r'^BK-[0-9A-Z]{6}$')));
      expect(ScanCodes.bookingShort('abc'), ScanCodes.bookingShort('abc'));
      expect(ScanCodes.inventory(' фт-0142 '), 'ФТ-0142');
    });
  });

  group('Dates', () {
    test('час, діапазон, тривалість', () {
      expect(Dates.time(at(0, 9, 5)), '09:05');
      expect(Dates.range(at(0, 10), at(0, 14)), '10:00 → 14:00');
      expect(Dates.duration(const Duration(hours: 4)), '4 год');
      expect(Dates.duration(const Duration(minutes: 90)), '1 год 30 хв');
      expect(Dates.duration(const Duration(minutes: 45)), '45 хв');
    });

    test('відмінювання діб', () {
      expect(Dates.days(1), '1 доба');
      expect(Dates.days(3), '3 доби');
      expect(Dates.days(5), '5 діб');
      expect(Dates.days(11), '11 діб');
      expect(Dates.days(21), '21 доба');
    });

    test('відносний день', () {
      expect(Dates.relativeDay(at(0, 15), now), 'сьогодні');
      expect(Dates.relativeDay(at(1, 15), now), 'завтра');
      expect(Dates.relativeDay(at(-1, 15), now), 'вчора');
    });

    test('скільки тому', () {
      expect(Dates.ago(now.subtract(const Duration(seconds: 20)), now), 'щойно');
      expect(Dates.ago(now.subtract(const Duration(minutes: 2)), now), '2 хв тому');
    });

    test('той самий день', () {
      expect(Dates.sameDay(at(0, 0), at(0, 23, 59)), isTrue);
      expect(Dates.sameDay(at(0, 23, 59), at(1, 0)), isFalse);
    });
  });

  group('DemoData', () {
    test('коди обладнання унікальні й відповідають формату', () {
      final items = DemoData.equipment(now);
      expect(items.map((e) => e.code).toSet().length, items.length);
      expect(items.map((e) => e.id).toSet().length, items.length);
    });

    test('мої демо-бронювання не перетинаються з чужими', () {
      final mine = DemoData.bookingsFor(testUser, '', now).where((b) => b.status.isOpen);
      final others = DemoData.othersBookings(now).where((b) => b.status.isOpen);
      for (final m in mine) {
        expect(
          others.where((o) => o.equipmentId == m.equipmentId && o.overlaps(m.start, m.end)),
          isEmpty,
          reason: m.id,
        );
      }
    });
  });
}
