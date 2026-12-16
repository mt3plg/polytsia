import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:polytsia/core/data/demo_data.dart';
import 'package:polytsia/core/data/models/models.dart';
import 'package:polytsia/core/data/repositories/booking_repository.dart';
import 'package:polytsia/core/data/repositories/category_repository.dart';
import 'package:polytsia/core/data/repositories/equipment_repository.dart';
import 'package:polytsia/core/data/storage/preferences_store.dart';
import 'package:polytsia/core/services/clock.dart';
import 'package:polytsia/features/catalog/bloc/catalog_bloc.dart';
import 'package:polytsia/features/catalog/bloc/favorites_cubit.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers.dart';

void main() {
  late PreferencesStore store;
  late InMemoryEquipmentRepository equipment;
  late InMemoryBookingRepository bookings;
  final clock = FixedClock(testNow);

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    store = PreferencesStore(await SharedPreferences.getInstance());
    equipment = InMemoryEquipmentRepository(seed: DemoData.equipment(testNow));
    bookings = InMemoryBookingRepository(seed: DemoData.othersBookings(testNow));
  });

  CatalogBloc build() => CatalogBloc(
    equipmentRepository: equipment,
    bookingRepository: bookings,
    categoryRepository: InMemoryCategoryRepository(seed: DemoData.categories),
    preferences: store,
    clock: clock,
  )..add(const CatalogSubscriptionRequested());

  Future<CatalogBloc> ready() async {
    final bloc = build();
    await bloc.stream.firstWhere((s) => s.status == CatalogStatus.ready && s.bookings.isNotEmpty);
    return bloc;
  }

  group('CatalogBloc', () {
    test('завантажує обладнання і бронювання', () async {
      final bloc = await ready();
      expect(bloc.state.equipment, hasLength(11));
      expect(bloc.state.categories, contains('Фотокамера'));
      // rode зайнятий виданим o8, prusa на сервісі
      final ids = bloc.state.availableNow.map((e) => e.id);
      expect(ids, isNot(contains('rode-nt-usb')));
      expect(ids, isNot(contains('prusa-mk4')));
      expect(ids, contains('canon-r6'));
      await bloc.close();
    });

    test('пошук за назвою, категорією і інвентарним номером', () async {
      final bloc = await ready();
      bloc.add(const CatalogQueryChanged('EPSON'));
      await pumpEventQueue();
      expect(bloc.state.visible({}).map((e) => e.id), ['epson-x49']);

      bloc.add(const CatalogQueryChanged('фотокамера'));
      await pumpEventQueue();
      expect(bloc.state.visible({}).map((e) => e.id), unorderedEquals(['canon-r6', 'sony-a7']));

      final code = DemoData.equipment(testNow).firstWhere((e) => e.id == 'quest-3').code;
      bloc.add(CatalogQueryChanged(code.toLowerCase()));
      await pumpEventQueue();
      expect(bloc.state.visible({}).map((e) => e.id), ['quest-3']);
      await bloc.close();
    });

    test('категорія, «лише вільні», обране і скидання', () async {
      final bloc = await ready();
      bloc.add(const CatalogCategorySelected('Мікрофон'));
      await pumpEventQueue();
      expect(bloc.state.visible({}).map((e) => e.id), unorderedEquals(['rode-nt-usb', 'shure-mv7']));

      bloc.add(const CatalogOnlyAvailableChanged(true));
      await pumpEventQueue();
      expect(bloc.state.visible({}).map((e) => e.id), ['shure-mv7']);
      expect(bloc.state.activeFilters, 1);

      bloc
        ..add(const CatalogCategorySelected(null))
        ..add(const CatalogOnlyAvailableChanged(false))
        ..add(const CatalogFavoritesOnlyChanged(true));
      await pumpEventQueue();
      expect(bloc.state.visible({'sony-a7', 'dell-xps'}).map((e) => e.id), unorderedEquals(['sony-a7', 'dell-xps']));

      bloc.add(const CatalogFiltersReset());
      await pumpEventQueue();
      expect(bloc.state.visible({}).length, 11);
      expect(bloc.state.activeFilters, 0);
      await bloc.close();
    });

    test('сортування: за назвою, за категорією, спочатку вільні', () async {
      final bloc = await ready();
      final byName = bloc.state.visible({}).map((e) => e.name.toLowerCase()).toList();
      expect(byName, [...byName]..sort());

      bloc.add(const CatalogSortChanged(CatalogSort.category));
      await pumpEventQueue();
      final cats = bloc.state.visible({}).map((e) => e.category).toList();
      expect(cats, [...cats]..sort());

      bloc.add(const CatalogSortChanged(CatalogSort.freeFirst));
      await pumpEventQueue();
      final kinds = bloc.state.visible({}).map((e) => bloc.state.availabilityOf(e).kind.index).toList();
      expect(kinds, [...kinds]..sort());
      await bloc.close();
    });

    test('сортування і «лише вільні» зберігаються в SharedPreferences', () async {
      final bloc = await ready();
      bloc
        ..add(const CatalogSortChanged(CatalogSort.freeFirst))
        ..add(const CatalogOnlyAvailableChanged(true));
      await pumpEventQueue();
      await bloc.close();
      expect(store.catalogSort, CatalogSort.freeFirst);
      expect(store.onlyAvailable, isTrue);

      // «перезапуск»: новий блок одразу з тими самими налаштуваннями
      final again = build();
      expect(again.state.sort, CatalogSort.freeFirst);
      expect(again.state.onlyAvailable, isTrue);
      await again.close();
    });

    test('списане не показується в каталозі, але є в адмінці', () async {
      final bloc = await ready();
      final quest = bloc.state.byId('quest-3')!;
      await equipment.update(quest.copyWith(state: EquipmentState.decommissioned));
      await pumpEventQueue();
      expect(bloc.state.listed.any((e) => e.id == 'quest-3'), isFalse);
      expect(bloc.state.equipment.any((e) => e.id == 'quest-3'), isTrue);
      await bloc.close();
    });

    test('нова річ з’являється без перезавантаження, вибрана категорія зникає разом з останньою річчю', () async {
      final bloc = await ready();
      final created = await equipment.create(
        DemoData.equipment(testNow).first.copyWith(id: '', code: 'ДР-0001', category: 'Дрон', name: 'DJI Mini 4'),
      );
      await pumpEventQueue();
      expect(bloc.state.categories, contains('Дрон'));
      bloc.add(const CatalogCategorySelected('Дрон'));
      await pumpEventQueue();
      await equipment.delete(created.id);
      await pumpEventQueue();
      expect(bloc.state.category, isNull);
      await bloc.close();
    });
  });

  group('FavoritesCubit', () {
    blocTest<FavoritesCubit, FavoritesState>(
      'додати й прибрати, окремо для кожного акаунта',
      build: () => FavoritesCubit(store),
      act: (cubit) async {
        cubit.userChanged('a');
        await cubit.toggle('canon-r6');
        await cubit.toggle('sony-a7');
        await cubit.toggle('canon-r6');
        cubit.userChanged('b');
        cubit.userChanged('a');
      },
      expect: () => [
        const FavoritesState(uid: 'a'),
        const FavoritesState(uid: 'a', ids: {'canon-r6'}),
        const FavoritesState(uid: 'a', ids: {'canon-r6', 'sony-a7'}),
        const FavoritesState(uid: 'a', ids: {'sony-a7'}),
        const FavoritesState(uid: 'b'),
        const FavoritesState(uid: 'a', ids: {'sony-a7'}),
      ],
      verify: (_) => expect(store.favorites('a'), {'sony-a7'}),
    );

    blocTest<FavoritesCubit, FavoritesState>(
      'без входу нічого не зберігає',
      build: () => FavoritesCubit(store),
      act: (cubit) => cubit.toggle('canon-r6'),
      expect: () => <FavoritesState>[],
    );
  });
}
