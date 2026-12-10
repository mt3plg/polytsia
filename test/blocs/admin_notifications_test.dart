import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:polytsia/core/data/demo_data.dart';
import 'package:polytsia/core/data/models/models.dart';
import 'package:polytsia/core/data/repositories/booking_repository.dart';
import 'package:polytsia/core/data/repositories/equipment_repository.dart';
import 'package:polytsia/core/data/repositories/notification_repository.dart';
import 'package:polytsia/core/data/storage/preferences_store.dart';
import 'package:polytsia/core/services/clock.dart';
import 'package:polytsia/features/admin/bloc/equipment_form_cubit.dart';
import 'package:polytsia/features/admin/bloc/requests_bloc.dart';
import 'package:polytsia/features/notifications/bloc/notifications_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers.dart';

void main() {
  final now = testNow;
  DateTime at(int day, int h, [int m = 0]) => DateTime(now.year, now.month, now.day + day, h, m);
  final clock = FixedClock(now);

  late InMemoryBookingRepository bookings;
  late InMemoryEquipmentRepository equipment;
  late InMemoryNotificationRepository notifications;
  late PreferencesStore store;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    store = PreferencesStore(await SharedPreferences.getInstance());
    equipment = InMemoryEquipmentRepository(seed: DemoData.equipment(now));
    bookings = InMemoryBookingRepository(seed: DemoData.othersBookings(now));
    notifications = InMemoryNotificationRepository(demoFor: (u) => DemoData.notificationsFor(u, now));
  });

  group('RequestsBloc', () {
    Future<RequestsBloc> ready() async {
      final bloc = RequestsBloc(
        bookingRepository: bookings,
        equipmentRepository: equipment,
        notificationRepository: notifications,
        clock: clock,
      )..add(const RequestsSubscriptionRequested());
      await bloc.stream.firstWhere((s) => s.status == RequestsStatus.ready && s.equipment.isNotEmpty);
      return bloc;
    }

    Future<RequestsState> decide(RequestsBloc bloc, String id, RequestDecision d, {String? reason}) async {
      final seq = bloc.state.notice?.seq ?? 0;
      bloc.add(RequestDecisionMade(id, d, reason: reason));
      final s = await bloc.stream.firstWhere((s) => (s.notice?.seq ?? 0) > seq);
      await pumpEventQueue();
      return s;
    }

    test('вкладки: нові (свіжі зверху), підтверджені, видані', () async {
      final bloc = await ready();
      expect(bloc.state.pending.map((b) => b.id), ['o4', 'o6', 'o7']);
      expect(bloc.state.confirmed.map((b) => b.id), containsAll(['o1', 'o2', 'o3', 'o5']));
      expect(bloc.state.issued.map((b) => b.id), ['o8']);
      await bloc.close();
    });

    test('перетини заявки видно до рішення', () async {
      final bloc = await ready();
      final o6 = bloc.state.byId('o6')!;
      expect(bloc.state.conflictsOf(o6).map((b) => b.id), ['o5']);
      expect(bloc.state.conflictsOf(bloc.state.byId('o4')!), isEmpty);
      await bloc.close();
    });

    test('підтвердження: статус, сповіщення власнику, повідомлення', () async {
      final bloc = await ready();
      final s = await decide(bloc, 'o4', RequestDecision.approve);
      expect(s.notice!.error, isFalse);
      expect(s.notice!.text, startsWith('Підтверджено: Meta Quest 3'));
      expect(bloc.state.byId('o4')!.status, BookingStatus.confirmed);
      expect(bloc.state.pending.any((b) => b.id == 'o4'), isFalse);
      final owner = await notifications.watchFor('demo-Марія Шевчук').first;
      expect(owner.single.kind, NotificationKind.confirmed);
      expect(owner.single.bookingId, 'o4');
      await bloc.close();
    });

    test('конфліктну заявку підтвердити не можна', () async {
      final bloc = await ready();
      final s = await decide(bloc, 'o6', RequestDecision.approve);
      expect(s.notice!.error, isTrue);
      expect(bloc.state.byId('o6')!.status, BookingStatus.pending);
      expect(bloc.state.busy, isEmpty);
      await bloc.close();
    });

    test('відхилення з причиною', () async {
      final bloc = await ready();
      await decide(bloc, 'o6', RequestDecision.reject, reason: 'Перетин з іншим бронюванням');
      final o6 = bloc.state.byId('o6')!;
      expect(o6.status, BookingStatus.rejected);
      expect(o6.rejectReason, 'Перетин з іншим бронюванням');
      final owner = await notifications.watchFor('demo-Іван Бондар').first;
      expect(owner.single.body, contains('Перетин з іншим бронюванням'));
      await bloc.close();
    });

    test('повний цикл: підтвердити → видати → прийняти повернення', () async {
      final bloc = await ready();
      await decide(bloc, 'o7', RequestDecision.approve);
      expect(bloc.state.confirmed.any((b) => b.id == 'o7'), isTrue);
      await decide(bloc, 'o7', RequestDecision.issue);
      expect(bloc.state.issued.any((b) => b.id == 'o7'), isTrue);
      await decide(bloc, 'o7', RequestDecision.complete);
      expect(bloc.state.byId('o7')!.status, BookingStatus.completed);
      expect(bloc.state.issued.any((b) => b.id == 'o7'), isFalse);
      await bloc.close();
    });
  });

  group('EquipmentValidators', () {
    test('назва, номер, місце, категорія', () {
      expect(EquipmentValidators.name(''), isNotNull);
      expect(EquipmentValidators.name('A'), isNotNull);
      expect(EquipmentValidators.name('Canon EOS R6'), isNull);
      expect(EquipmentValidators.name('x' * 41), isNotNull);
      expect(EquipmentValidators.code('ФТ-0142'), isNull);
      expect(EquipmentValidators.code('vr-0004'), isNull);
      expect(EquipmentValidators.code('ФТ0142'), isNotNull);
      expect(EquipmentValidators.code('ФТ-14'), isNotNull);
      expect(EquipmentValidators.code(''), isNotNull);
      expect(EquipmentValidators.room(' '), isNotNull);
      expect(EquipmentValidators.room('ауд. 214'), isNull);
      expect(EquipmentValidators.category(''), isNotNull);
      expect(EquipmentValidators.category('Дрон'), isNull);
    });
  });

  group('EquipmentFormCubit', () {
    EquipmentFormCubit form({Equipment? initial}) =>
        EquipmentFormCubit(equipmentRepository: equipment, bookingRepository: bookings, initial: initial, clock: clock);
    Equipment byId(String id) => DemoData.equipment(now).firstWhere((e) => e.id == id);

    test('створення нової речі', () async {
      final cubit = form();
      expect(cubit.state.isNew, isTrue);
      cubit
        ..setName('  DJI Mini 4 Pro ')
        ..setCategory('Дрон', illustration: 'camera')
        ..setCode('др-0001')
        ..setRoom('ауд. 214')
        ..setKit('Пульт, 3 акумулятори, , Кейс')
        ..addPhoto()
        ..addPhoto()
        ..changeMaxDays(1);
      expect(cubit.state.dirty, isTrue);
      expect(cubit.state.draft.code, 'ДР-0001');
      expect(cubit.state.draft.kit, ['Пульт', '3 акумулятори', 'Кейс']);
      // у заготовці вже є одна обкладинка
      expect(cubit.state.draft.photos, hasLength(3));
      await cubit.save();
      expect(cubit.state.status, EquipmentFormStatus.saved);
      expect(cubit.state.dirty, isFalse);
      final saved = (await equipment.watchAll().first).firstWhere((e) => e.code == 'ДР-0001');
      expect(saved.name, 'DJI Mini 4 Pro');
      expect(saved.category, 'Дрон');
      expect(saved.id, isNotEmpty);
      await cubit.close();
    });

    test('порожня форма не зберігається', () async {
      final cubit = form();
      await cubit.save();
      expect(cubit.state.status, EquipmentFormStatus.editing);
      expect(cubit.state.error, 'Вкажіть назву');
      await cubit.close();
    });

    test('зайнятий інвентарний номер → помилка від репозиторію', () async {
      final cubit = form()
        ..setName('Ще одна камера')
        ..setCategory('Фотокамера')
        ..setCode(byId('sony-a7').code)
        ..setRoom('ауд. 214');
      await cubit.save();
      expect(cubit.state.status, EquipmentFormStatus.editing);
      expect(cubit.state.error, contains('уже використовується'));
      await cubit.close();
    });

    test('редагування: стан «сервіс» з датою, ліміт 1–14, фото до 5', () async {
      final cubit = form(initial: byId('dell-xps'));
      expect(cubit.state.isNew, isFalse);
      cubit.setState(EquipmentState.service);
      expect(cubit.state.draft.serviceUntil, at(7, 0));
      cubit.setServiceUntil(at(3, 0));
      for (var i = 0; i < 20; i++) {
        cubit.changeMaxDays(1);
      }
      expect(cubit.state.draft.maxDays, 14);
      for (var i = 0; i < 20; i++) {
        cubit.changeMaxDays(-1);
      }
      expect(cubit.state.draft.maxDays, 1);
      for (var i = 0; i < 10; i++) {
        cubit.addPhoto();
      }
      expect(cubit.state.draft.photos, hasLength(Equipment.maxPhotos));
      cubit.removePhoto(0);
      expect(cubit.state.draft.background, cubit.state.draft.photos.first);
      await cubit.save();
      final saved = (await equipment.watchAll().first).firstWhere((e) => e.id == 'dell-xps');
      expect(saved.state, EquipmentState.service);
      expect(saved.serviceUntil, at(3, 0));
      expect(saved.maxDays, 1);

      // повернення в «доступно» прибирає дату сервісу
      cubit.setState(EquipmentState.available);
      expect(cubit.state.draft.serviceUntil, isNull);
      await cubit.close();
    });

    test('видалити річ з відкритими бронюваннями не можна', () async {
      final cubit = form(initial: byId('quest-3'));
      await cubit.delete();
      expect(cubit.state.status, EquipmentFormStatus.editing);
      expect(cubit.state.error, contains('(2)'));
      expect((await equipment.watchAll().first).any((e) => e.id == 'quest-3'), isTrue);
      await cubit.close();
    });

    test('прострочене видане теж блокує видалення', () async {
      await bookings.create(
        Booking(
          id: '',
          equipmentId: 'dell-xps',
          userId: 'u',
          userName: 'Хтось',
          userGroup: '',
          start: at(-2, 9),
          end: at(-1, 9),
          status: BookingStatus.issued,
          createdAt: now,
        ),
      );
      final cubit = form(initial: byId('dell-xps'));
      await cubit.delete();
      expect(cubit.state.status, EquipmentFormStatus.editing);
      await cubit.close();
    });

    blocTest<EquipmentFormCubit, EquipmentFormState>(
      'вільну річ видаляє',
      build: () => form(initial: byId('dell-xps')),
      act: (cubit) => cubit.delete(),
      expect: () => [
        isA<EquipmentFormState>().having((s) => s.status, 'status', EquipmentFormStatus.deleting),
        isA<EquipmentFormState>().having((s) => s.status, 'status', EquipmentFormStatus.deleted),
      ],
      verify: (_) async => expect((await equipment.watchAll().first).any((e) => e.id == 'dell-xps'), isFalse),
    );
  });

  group('NotificationsBloc', () {
    Future<NotificationsBloc> ready() async {
      final bloc = NotificationsBloc(repository: notifications, preferences: store, clock: clock)
        ..add(const NotificationsUserChanged(testUser));
      await bloc.stream.firstWhere((s) => s.status == NotificationsStatus.ready);
      return bloc;
    }

    test('сьогодні / раніше, кількість непрочитаних', () async {
      final bloc = await ready();
      final s = bloc.state;
      expect(s.items, hasLength(4));
      expect(s.today.length + s.earlier.length, 4);
      expect(s.today, isNotEmpty);
      expect(s.unread, greaterThan(0));
      await bloc.close();
    });

    test('відкриття позначає прочитаним, «усі прочитані» — усі', () async {
      final bloc = await ready();
      final before = bloc.state.unread;
      final first = bloc.state.items.firstWhere((n) => !n.read);
      bloc.add(NotificationOpened(first.id));
      await pumpEventQueue();
      expect(bloc.state.unread, before - 1);
      bloc.add(const NotificationsAllReadRequested());
      await pumpEventQueue();
      expect(bloc.state.unread, 0);
      await bloc.close();
    });

    test('перемикач push зберігається для користувача', () async {
      final bloc = await ready();
      expect(bloc.state.pushEnabled, isTrue);
      bloc.add(const NotificationsPushToggled(false));
      await pumpEventQueue();
      expect(bloc.state.pushEnabled, isFalse);
      expect(store.pushEnabled(testUser.uid), isFalse);
      await bloc.close();

      final again = await ready();
      expect(again.state.pushEnabled, isFalse);
      await again.close();
    });

    test('нове сповіщення від лаборанта з’являється наживо', () async {
      final bloc = await ready();
      await notifications.add(
        AppNotification(
          id: 'fresh',
          userId: testUser.uid,
          kind: NotificationKind.confirmed,
          title: 'Підтверджено',
          body: '…',
          createdAt: now,
        ),
      );
      await pumpEventQueue();
      expect(bloc.state.items.first.id, 'fresh');
      await bloc.close();
    });
  });
}
