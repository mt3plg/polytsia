import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:polytsia/core/data/demo_data.dart';
import 'package:polytsia/core/data/models/models.dart';
import 'package:polytsia/core/data/repositories/booking_repository.dart';
import 'package:polytsia/core/data/repositories/equipment_repository.dart';
import 'package:polytsia/core/data/storage/preferences_store.dart';
import 'package:polytsia/core/services/clock.dart';
import 'package:polytsia/features/bookings/bloc/booking_form_cubit.dart';
import 'package:polytsia/features/bookings/bloc/bookings_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers.dart';

void main() {
  final now = testNow;
  DateTime at(int day, int h, [int m = 0]) => DateTime(now.year, now.month, now.day + day, h, m);
  final items = DemoData.equipment(now);
  Equipment eq(String id) => items.firstWhere((e) => e.id == id);

  late InMemoryBookingRepository bookings;
  late InMemoryEquipmentRepository equipment;
  late PreferencesStore store;
  final clock = FixedClock(now);

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    store = PreferencesStore(await SharedPreferences.getInstance());
    equipment = InMemoryEquipmentRepository(seed: items);
    bookings = InMemoryBookingRepository(
      seed: DemoData.othersBookings(now),
      demoFor: (u, g) => DemoData.bookingsFor(u, g, now),
    );
  });

  group('BookingsBloc', () {
    Future<BookingsBloc> ready() async {
      final bloc = BookingsBloc(bookingRepository: bookings, equipmentRepository: equipment, clock: clock)
        ..add(const BookingsUserChanged(testUser));
      await bloc.stream.firstWhere((s) => s.status == BookingsStatus.ready && s.equipment.isNotEmpty);
      return bloc;
    }

    test('вкладки й лічильники з моїх бронювань', () async {
      final bloc = await ready();
      final s = bloc.state;
      expect(s.mine, hasLength(6));
      expect(s.segment(BookingSegment.active).map((b) => b.id), ['${testUser.uid}-b1']);
      expect(s.segment(BookingSegment.upcoming).map((b) => b.id), ['${testUser.uid}-b2', '${testUser.uid}-b3']);
      expect(s.segment(BookingSegment.history), hasLength(3));
      expect(s.current?.id, '${testUser.uid}-b1');
      expect(s.completedCount, 1);
      expect(s.overdueCount, 0);
      // чужі заявки в «моїх» не потрапляють
      expect(s.mine.any((b) => b.id == 'o4'), isFalse);
      await bloc.close();
    });

    test('скасування майбутнього бронювання', () async {
      final bloc = await ready();
      final id = '${testUser.uid}-b2';
      bloc.add(BookingCancelRequested(id));
      await bloc.stream.firstWhere((s) => s.notice != null);
      await pumpEventQueue();
      expect(bloc.state.byId(id)!.status, BookingStatus.cancelled);
      expect(bloc.state.segment(BookingSegment.history).any((b) => b.id == id), isTrue);
      expect(bloc.state.notice!.error, isFalse);
      await bloc.close();
    });

    test('видане скасувати не можна', () async {
      final bloc = await ready();
      bloc.add(BookingCancelRequested('${testUser.uid}-b1'));
      final s = await bloc.stream.firstWhere((s) => s.notice != null);
      expect(s.notice!.error, isTrue);
      expect(bloc.state.byId('${testUser.uid}-b1')!.status, BookingStatus.issued);
      await bloc.close();
    });

    test('продовження на годину, якщо далі вільно', () async {
      final bloc = await ready();
      final b1 = bloc.state.byId('${testUser.uid}-b1')!;
      bloc.add(BookingExtendRequested(b1.id));
      await bloc.stream.firstWhere((s) => s.notice != null);
      await pumpEventQueue();
      expect(bloc.state.byId(b1.id)!.end, b1.end.add(const Duration(hours: 1)));
      await bloc.close();
    });

    test('продовження впирається в чуже бронювання', () async {
      final bloc = await ready();
      final b1 = bloc.state.byId('${testUser.uid}-b1')!;
      await bookings.create(
        Booking(
          id: '',
          equipmentId: b1.equipmentId,
          userId: 'other',
          userName: 'Інша Людина',
          userGroup: '',
          start: b1.end,
          end: b1.end.add(const Duration(hours: 2)),
          status: BookingStatus.confirmed,
          createdAt: now,
        ),
      );
      bloc.add(BookingExtendRequested(b1.id));
      final s = await bloc.stream.firstWhere((s) => s.notice != null);
      expect(s.notice!.text, contains('уже заброньовано'));
      expect(bloc.state.byId(b1.id)!.end, b1.end);
      await bloc.close();
    });

    test('продовження не виходить за ліміт діб', () async {
      final bloc = await ready();
      final b2 = bloc.state.byId('${testUser.uid}-b2')!; // проєктор, ліміт 1 доба
      bloc.add(BookingExtendRequested(b2.id, by: const Duration(hours: 23)));
      final s = await bloc.stream.firstWhere((s) => s.notice != null);
      expect(s.notice!.error, isTrue);
      expect(s.notice!.text, contains('ліміт'));
      await bloc.close();
    });

    test('видалена річ не ламає список', () async {
      final bloc = await ready();
      await equipment.delete('sony-xm5');
      await pumpEventQueue();
      final b4 = bloc.state.byId('${testUser.uid}-b4')!;
      expect(bloc.state.equipmentOf(b4).name, 'Видалена позиція');
      await bloc.close();
    });

    test('демо-бронювання з’являються, коли firebase вже знає ім’я (одразу після реєстрації його ще немає)', () async {
      const noName = AppUser(uid: 'uid-fresh', email: 'fresh@example.com');
      final bloc = BookingsBloc(bookingRepository: bookings, equipmentRepository: equipment, clock: clock)
        ..add(const BookingsUserChanged(noName));
      await bloc.stream.firstWhere((s) => s.status == BookingsStatus.ready);
      expect(bloc.state.mine, isEmpty);

      bloc.add(
        const BookingsUserChanged(AppUser(uid: 'uid-fresh', email: 'fresh@example.com', displayName: 'Ірина Петренко')),
      );
      await bloc.stream.firstWhere((s) => s.status == BookingsStatus.ready && s.mine.isNotEmpty);
      expect(bloc.state.mine.map((b) => b.userName).toSet(), {'Ірина Петренко'});
      await bloc.close();
    });

    blocTest<BookingsBloc, BookingsState>(
      'вихід очищає список',
      build: () => BookingsBloc(bookingRepository: bookings, equipmentRepository: equipment, clock: clock),
      act: (bloc) async {
        bloc.add(const BookingsUserChanged(testUser));
        await pumpEventQueue();
        bloc.add(const BookingsUserChanged(null));
      },
      verify: (bloc) {
        expect(bloc.state.status, BookingsStatus.initial);
        expect(bloc.state.mine, isEmpty);
      },
    );
  });

  group('BookingFormCubit', () {
    BookingFormCubit form(String id, {Booking? editing}) => BookingFormCubit(
      repository: bookings,
      equipment: eq(id),
      user: testUser,
      userGroup: 'ПЗ-33',
      editing: editing,
      preferences: store,
      clock: clock,
    );

    test('пропонує перший вільний інтервал, не раніше зараз', () async {
      final cubit = form('quest-3');
      await pumpEventQueue();
      expect(cubit.state.start, at(0, 9, 30));
      expect(cubit.state.duration, const Duration(hours: 2));
      expect(cubit.state.problem, isNull);
      await cubit.close();
    });

    test('інший день: обхід зайнятих інтервалів, крапки в стрічці днів', () async {
      final cubit = form('quest-3');
      await pumpEventQueue();
      expect(cubit.state.days, hasLength(7));
      expect(cubit.state.othersOn(at(3, 0)), hasLength(2));
      cubit.selectDay(at(3, 0));
      // 10–12 перетинається з o3 (9–11), 11–13 з o4 (12–16) — перший вільний 16:00
      expect(cubit.state.start, at(3, 16));
      expect(cubit.state.end, at(3, 18));
      expect(cubit.state.problem, isNull);
      await cubit.close();
    });

    test('перевірки: перетин, минуле, коротко, ліміт, сервіс', () async {
      final cubit = form('quest-3');
      await pumpEventQueue();
      cubit
        ..selectDay(at(3, 0))
        ..setStart(at(3, 10));
      expect(cubit.state.problem, startsWith('Перетин 10:00–11:00'));
      expect(cubit.state.canSubmit, isFalse);

      cubit
        ..selectDay(at(0, 0))
        ..setStart(at(0, 8));
      expect(cubit.state.startsInPast, isTrue);

      cubit
        ..setStart(at(1, 10))
        ..setEnd(at(1, 10, 15));
      expect(cubit.state.problem, 'Мінімальна тривалість — 30 хв');

      cubit.setEnd(at(4, 10));
      expect(cubit.state.problem, contains('ліміт'));
      await cubit.close();

      final service = form('prusa-mk4');
      await pumpEventQueue();
      expect(service.state.unavailable, isTrue);
      expect(service.state.problem, contains('сервіс'));
      await service.close();
    });

    test('перетин з’являється наживо, коли хтось інший бронює той самий час', () async {
      final cubit = form('dell-xps');
      await pumpEventQueue();
      cubit.setStart(at(1, 10));
      expect(cubit.state.problem, isNull);
      await bookings.create(
        Booking(
          id: '',
          equipmentId: 'dell-xps',
          userId: 'other',
          userName: 'Інша Людина',
          userGroup: '',
          start: at(1, 11),
          end: at(1, 12),
          status: BookingStatus.pending,
          createdAt: now,
        ),
      );
      await pumpEventQueue();
      expect(cubit.state.problem, startsWith('Перетин'));
      await cubit.close();
    });

    test('нове бронювання речі з підтвердженням → очікує', () async {
      final cubit = form('quest-3');
      await pumpEventQueue();
      cubit
        ..setStart(at(1, 10))
        ..setPurpose('Курсова')
        ..setNote('  Демонстрація проєкту  ')
        ..setRemind(false);
      await cubit.submit();
      expect(cubit.state.status, BookingFormStatus.success);
      expect(cubit.state.resultStatus, BookingStatus.pending);
      final created = bookings.snapshot.last;
      expect(created.userId, testUser.uid);
      expect(created.userGroup, 'ПЗ-33');
      expect(created.purpose, 'Курсова');
      expect(created.note, 'Демонстрація проєкту');
      expect(created.start, at(1, 10));
      // вибір нагадування запам’ятовується для наступних бронювань
      expect(store.remindByDefault(testUser.uid), isFalse);
      await cubit.close();
    });

    test('річ без підтвердження → одразу підтверджено', () async {
      final cubit = form('shure-mv7');
      await pumpEventQueue();
      await cubit.submit();
      expect(cubit.state.resultStatus, BookingStatus.confirmed);
      await cubit.close();
    });

    test('редагування: та сама заявка, новий час знову чекає підтвердження', () async {
      await bookings.seedDemo(testUser);
      final b2 = bookings.snapshot.firstWhere((b) => b.id == '${testUser.uid}-b2'); // epson, без підтвердження
      final b3 = bookings.snapshot.firstWhere((b) => b.id == '${testUser.uid}-b3'); // rode, без підтвердження
      expect(b2.status, BookingStatus.confirmed);

      final cubit = form('rode-nt-usb', editing: b3);
      expect(cubit.state.isEditing, isTrue);
      expect(cubit.state.start, b3.start);
      await cubit.close();

      final edit = form('epson-x49', editing: b2);
      await pumpEventQueue();
      // власне бронювання не рахується перетином
      expect(edit.state.problem, isNull);
      edit.setStart(b2.start.add(const Duration(hours: 1)));
      await edit.submit();
      final updated = bookings.snapshot.firstWhere((b) => b.id == b2.id);
      expect(updated.start, b2.start.add(const Duration(hours: 1)));
      expect(updated.status, BookingStatus.confirmed);
      expect(bookings.snapshot.where((b) => b.userId == testUser.uid), hasLength(6));
      await edit.close();
    });

    test('редагування лише мети не скидає підтвердження', () async {
      await bookings.seedDemo(testUser);
      final confirmedQuest = await bookings.create(
        Booking(
          id: '',
          equipmentId: 'quest-3',
          userId: testUser.uid,
          userName: testUser.name,
          userGroup: '',
          start: at(5, 10),
          end: at(5, 12),
          status: BookingStatus.confirmed,
          createdAt: now,
        ),
      );
      final cubit = form('quest-3', editing: confirmedQuest);
      await pumpEventQueue();
      cubit.setPurpose('Захід');
      await cubit.submit();
      expect(cubit.state.resultStatus, BookingStatus.confirmed);
      await cubit.close();
    });

    test('якщо хтось встиг раніше — помилка, аркуш лишається відкритим', () async {
      final cubit = form('dell-xps');
      await pumpEventQueue();
      cubit.setStart(at(1, 10));
      // інший користувач записався між перевіркою і натисканням
      final race = bookings.create(
        Booking(
          id: '',
          equipmentId: 'dell-xps',
          userId: 'other',
          userName: 'Інша Людина',
          userGroup: '',
          start: at(1, 10),
          end: at(1, 11),
          status: BookingStatus.pending,
          createdAt: now,
        ),
      );
      final submit = cubit.submit();
      await Future.wait([race, submit]);
      expect(cubit.state.status, BookingFormStatus.editing);
      expect(cubit.state.error, isNotNull);
      await cubit.close();
    });
  });
}
