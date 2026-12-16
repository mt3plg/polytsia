import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:polytsia/core/data/demo_data.dart';
import 'package:polytsia/core/data/models/models.dart';
import 'package:polytsia/core/data/repositories/booking_repository.dart';
import 'package:polytsia/core/data/repositories/category_repository.dart';
import 'package:polytsia/core/data/repositories/data_failure.dart';
import 'package:polytsia/core/data/repositories/equipment_repository.dart';
import 'package:polytsia/core/data/repositories/media_repository.dart';
import 'package:polytsia/core/data/repositories/notification_repository.dart';
import 'package:polytsia/core/data/repositories/profile_repository.dart';
import 'package:polytsia/core/services/clock.dart';
import 'package:polytsia/core/utils/scan_codes.dart';
import 'package:polytsia/features/admin/bloc/equipment_form_bloc.dart';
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
  late InMemoryCategoryRepository categories;
  late InMemoryMediaRepository media;
  late LocalProfileRepository profiles;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    profiles = LocalProfileRepository(await SharedPreferences.getInstance());
    categories = InMemoryCategoryRepository(seed: DemoData.categories);
    media = InMemoryMediaRepository();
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

    test('скан QR: видає підтверджене, пояснює, чому не можна інше', () async {
      final bloc = await ready();
      Future<RequestsNotice> scan(String raw) async {
        final seq = bloc.state.notice?.seq ?? 0;
        bloc.add(RequestScanned(raw));
        final s = await bloc.stream.firstWhere((s) => (s.notice?.seq ?? 0) > seq);
        await pumpEventQueue();
        return s.notice!;
      }

      expect((await scan(ScanCodes.booking('o1'))).text, startsWith('Видано'));
      expect(bloc.state.byId('o1')!.status, BookingStatus.issued);
      expect((await scan(ScanCodes.booking('o1'))).text, startsWith('Уже видано'));
      expect((await scan(ScanCodes.bookingShort('o4'))).text, 'Заявку ще не підтверджено');
      expect((await scan('щось інше')).error, isTrue);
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

  group('EquipmentFormBloc', () {
    EquipmentFormBloc form({Equipment? initial}) => EquipmentFormBloc(
      equipmentRepository: equipment,
      bookingRepository: bookings,
      mediaRepository: media,
      categoryRepository: categories,
      responsible: DemoData.labAssistant,
      knownCategories: {for (final c in DemoData.categories) c.name},
      initial: initial,
      clock: clock,
    );
    Equipment byId(String id) => DemoData.equipment(now).firstWhere((e) => e.id == id);
    Future<void> settle(EquipmentFormBloc bloc) => pumpEventQueue();
    Future<Equipment?> stored(String id) async =>
        (await equipment.watchAll().first).where((e) => e.id == id).firstOrNull;

    test('створення нової речі: фото завантажуються у equipment/{id}, нова категорія — у categories', () async {
      final bloc = form();
      expect(bloc.state.isNew, isTrue);
      bloc
        ..add(const EquipmentNameChanged('  DJI Mini 4 Pro '))
        ..add(const EquipmentCategoryChanged('Дрон', illustration: 'camera'))
        ..add(const EquipmentCodeChanged('др-0001'))
        ..add(const EquipmentRoomChanged('ауд. 214'))
        ..add(const EquipmentKitChanged('Пульт, 3 акумулятори, , Кейс'))
        ..add(const EquipmentPhotoAdded('/tmp/a.jpg'))
        ..add(const EquipmentPhotoAdded('/tmp/b.jpg'))
        ..add(const EquipmentMaxDaysStepped(1));
      await settle(bloc);
      expect(bloc.state.dirty, isTrue);
      expect(bloc.state.draft.code, 'ДР-0001');
      expect(bloc.state.draft.kit, ['Пульт', '3 акумулятори', 'Кейс']);
      expect(bloc.state.photos.every((p) => p.isLocal), isTrue);
      expect(media.uploaded, isEmpty, reason: 'до збереження у сховище нічого не йде');

      bloc.add(const EquipmentSaveRequested());
      await bloc.stream.firstWhere((s) => s.status == EquipmentFormStatus.saved);
      expect(bloc.state.dirty, isFalse);
      final saved = (await equipment.watchAll().first).firstWhere((e) => e.code == 'ДР-0001');
      expect(saved.name, 'DJI Mini 4 Pro');
      expect(saved.category, 'Дрон');
      expect(saved.responsible, DemoData.labAssistant);
      expect(saved.photos, hasLength(2));
      expect(saved.photos.every((p) => p.path.startsWith('equipment/${saved.id}/')), isTrue);
      expect(saved.cover!.url, '/tmp/a.jpg');
      final cats = await categories.watchAll().first;
      expect(cats.last.name, 'Дрон');
      expect(cats.last.order, DemoData.categories.length + 1);
      await bloc.close();
    });

    test('порожня форма не зберігається', () async {
      final bloc = form()..add(const EquipmentSaveRequested());
      await settle(bloc);
      expect(bloc.state.status, EquipmentFormStatus.editing);
      expect(bloc.state.error, 'Вкажіть назву');
      await bloc.close();
    });

    test('зайнятий інвентарний номер → помилка, завантажені фото прибираються', () async {
      final bloc = form()
        ..add(const EquipmentNameChanged('Ще одна камера'))
        ..add(const EquipmentCategoryChanged('Фотокамера'))
        ..add(EquipmentCodeChanged(byId('sony-a7').code))
        ..add(const EquipmentRoomChanged('ауд. 214'))
        ..add(const EquipmentPhotoAdded('/tmp/c.jpg'))
        ..add(const EquipmentSaveRequested());
      await settle(bloc);
      expect(bloc.state.status, EquipmentFormStatus.editing);
      expect(bloc.state.error, contains('уже використовується'));
      expect(media.deleted, media.uploaded);
      await bloc.close();
    });

    test('помилка сховища не створює запис', () async {
      media.failWith = const DataFailure('Немає з’єднання з сервером.');
      final before = (await equipment.watchAll().first).length;
      final bloc = form()
        ..add(const EquipmentNameChanged('Камера'))
        ..add(const EquipmentCategoryChanged('Фотокамера'))
        ..add(const EquipmentCodeChanged('ФТ-0999'))
        ..add(const EquipmentRoomChanged('ауд. 214'))
        ..add(const EquipmentPhotoAdded('/tmp/d.jpg'))
        ..add(const EquipmentSaveRequested());
      await settle(bloc);
      expect(bloc.state.error, 'Немає з’єднання з сервером.');
      expect(await equipment.watchAll().first, hasLength(before));
      await bloc.close();
    });

    test('редагування: стан «сервіс» з датою, ліміт 1–14, фото до 5', () async {
      final bloc = form(initial: byId('dell-xps'));
      expect(bloc.state.isNew, isFalse);
      bloc.add(const EquipmentStateChanged(EquipmentState.service));
      await settle(bloc);
      expect(bloc.state.draft.serviceUntil, at(7, 0));
      bloc.add(EquipmentServiceUntilChanged(at(3, 0)));
      for (var i = 0; i < 20; i++) {
        bloc.add(const EquipmentMaxDaysStepped(1));
      }
      await settle(bloc);
      expect(bloc.state.draft.maxDays, 14);
      for (var i = 0; i < 20; i++) {
        bloc.add(const EquipmentMaxDaysStepped(-1));
      }
      for (var i = 0; i < 10; i++) {
        bloc.add(EquipmentPhotoAdded('/tmp/$i.jpg'));
      }
      await settle(bloc);
      expect(bloc.state.draft.maxDays, 1);
      expect(bloc.state.photos, hasLength(Equipment.maxPhotos));
      expect(bloc.state.canAddPhoto, isFalse);
      bloc
        ..add(const EquipmentPhotoRemoved(0))
        ..add(const EquipmentSaveRequested());
      await bloc.stream.firstWhere((s) => s.status == EquipmentFormStatus.saved);
      final saved = (await stored('dell-xps'))!;
      expect(saved.state, EquipmentState.service);
      expect(saved.serviceUntil, at(3, 0));
      expect(saved.maxDays, 1);
      expect(saved.photos, hasLength(Equipment.maxPhotos - 1));
      expect(saved.cover!.url, '/tmp/1.jpg');

      // повернення в «доступно» прибирає дату сервісу
      bloc.add(const EquipmentStateChanged(EquipmentState.available));
      await settle(bloc);
      expect(bloc.state.draft.serviceUntil, isNull);
      await bloc.close();
    });

    test('прибране збережене фото видаляється зі сховища лише після збереження', () async {
      const old = MediaFile(
        path: 'equipment/dell-xps/1.jpg',
        url: 'https://x/1.jpg',
        thumbPath: 'equipment/dell-xps/1_thumb.jpg',
        thumbUrl: 'https://x/1_thumb.jpg',
        size: 10,
      );
      final bloc = form(initial: byId('dell-xps').copyWith(photos: const [old]));
      bloc.add(const EquipmentPhotoRemoved(0));
      await settle(bloc);
      expect(bloc.state.removed, [old]);
      expect(media.deleted, isEmpty);
      bloc.add(const EquipmentSaveRequested());
      await bloc.stream.firstWhere((s) => s.status == EquipmentFormStatus.saved);
      expect(media.deleted, [old]);
      expect((await stored('dell-xps'))!.photos, isEmpty);
      await bloc.close();
    });

    test('видалити річ з відкритими бронюваннями не можна', () async {
      final bloc = form(initial: byId('quest-3'))..add(const EquipmentDeleteRequested());
      await settle(bloc);
      expect(bloc.state.status, EquipmentFormStatus.editing);
      expect(bloc.state.error, contains('(2)'));
      expect((await equipment.watchAll().first).any((e) => e.id == 'quest-3'), isTrue);
      await bloc.close();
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
      final bloc = form(initial: byId('dell-xps'))..add(const EquipmentDeleteRequested());
      await settle(bloc);
      expect(bloc.state.status, EquipmentFormStatus.editing);
      await bloc.close();
    });

    blocTest<EquipmentFormBloc, EquipmentFormState>(
      'вільну річ видаляє разом з фото',
      build: () => form(
        initial: byId('dell-xps').copyWith(
          photos: const [
            MediaFile(path: 'equipment/dell-xps/1.jpg', url: 'u', thumbPath: 't', thumbUrl: 'tu', size: 1),
          ],
        ),
      ),
      act: (bloc) => bloc.add(const EquipmentDeleteRequested()),
      expect: () => [
        isA<EquipmentFormState>().having((s) => s.status, 'status', EquipmentFormStatus.deleting),
        isA<EquipmentFormState>().having((s) => s.status, 'status', EquipmentFormStatus.deleted),
      ],
      verify: (_) async {
        expect((await equipment.watchAll().first).any((e) => e.id == 'dell-xps'), isFalse);
        expect(media.deleted.single.path, 'equipment/dell-xps/1.jpg');
      },
    );
  });

  group('NotificationsBloc', () {
    Future<NotificationsBloc> ready() async {
      final bloc = NotificationsBloc(repository: notifications, profiles: profiles, clock: clock)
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

    test('перемикач push зберігається в профілі користувача', () async {
      final bloc = await ready();
      expect(bloc.state.pushEnabled, isTrue);
      bloc.add(const NotificationsPushToggled(false));
      await pumpEventQueue();
      expect(bloc.state.pushEnabled, isFalse);
      expect((await profiles.load(testUser.uid)).pushEnabled, isFalse);
      await bloc.close();

      // налаштування приходить з профілю, окремо від списку сповіщень
      final again = await ready();
      await pumpEventQueue();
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
