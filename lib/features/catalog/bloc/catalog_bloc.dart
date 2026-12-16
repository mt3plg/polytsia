import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/data/models/models.dart';
import '../../../core/data/repositories/booking_repository.dart';
import '../../../core/data/repositories/category_repository.dart';
import '../../../core/data/repositories/equipment_repository.dart';
import '../../../core/data/storage/preferences_store.dart';
import '../../../core/services/clock.dart';

part 'catalog_event.dart';
part 'catalog_state.dart';

// каталог: список обладнання, його доступність і всі фільтри. спільний для головної, каталогу й адмінки
class CatalogBloc extends Bloc<CatalogEvent, CatalogState> {
  CatalogBloc({
    required EquipmentRepository equipmentRepository,
    required BookingRepository bookingRepository,
    required CategoryRepository categoryRepository,
    required PreferencesStore preferences,
    Clock clock = const Clock(),
  }) : _equipment = equipmentRepository,
       _bookings = bookingRepository,
       _categories = categoryRepository,
       _preferences = preferences,
       _clock = clock,
       super(CatalogState(now: clock.now(), sort: preferences.catalogSort, onlyAvailable: preferences.onlyAvailable)) {
    on<CatalogSubscriptionRequested>(_onSubscriptionRequested, transformer: restartable());
    on<CatalogQueryChanged>((event, emit) => emit(state.copyWith(query: event.query)));
    on<CatalogCategorySelected>((event, emit) => emit(state.copyWith(category: () => event.category)));
    on<CatalogFavoritesOnlyChanged>((event, emit) => emit(state.copyWith(onlyFavorites: event.value)));
    on<CatalogSortChanged>(_onSortChanged);
    on<CatalogOnlyAvailableChanged>(_onOnlyAvailableChanged);
    on<CatalogFiltersReset>(_onFiltersReset);
    on<CatalogClockTicked>((event, emit) => emit(state.copyWith(now: _clock.now())));
  }

  final EquipmentRepository _equipment;
  final BookingRepository _bookings;
  final CategoryRepository _categories;
  final PreferencesStore _preferences;
  final Clock _clock;

  Future<void> _onSubscriptionRequested(CatalogSubscriptionRequested event, Emitter<CatalogState> emit) async {
    emit(state.copyWith(status: CatalogStatus.loading));
    await Future.wait([
      emit.onEach<List<Equipment>>(
        _equipment.watchAll(),
        onData: (items) {
          // категорію могли видалити разом з останньою річчю
          final keep = state.category == null || items.any((e) => e.category == state.category);
          emit(
            state.copyWith(
              status: CatalogStatus.ready,
              equipment: items,
              now: _clock.now(),
              category: keep ? null : () => null,
            ),
          );
        },
        onError: (_, _) => emit(state.copyWith(status: CatalogStatus.failure)),
      ),
      emit.onEach<List<Booking>>(
        _bookings.watchAll(),
        onData: (bookings) => emit(state.copyWith(bookings: bookings, now: _clock.now())),
        // без бронювань каталог усе одно показуємо, просто всі речі виглядатимуть вільними
        onError: (_, _) {},
      ),
      emit.onEach<List<Category>>(
        _categories.watchAll(),
        onData: (categories) => emit(state.copyWith(categoryList: categories)),
        onError: (_, _) {},
      ),
    ]);
  }

  // сортування і «лише вільні» запам’ятовуємо між запусками
  Future<void> _onSortChanged(CatalogSortChanged event, Emitter<CatalogState> emit) async {
    emit(state.copyWith(sort: event.sort));
    await _preferences.setCatalogSort(event.sort);
  }

  Future<void> _onOnlyAvailableChanged(CatalogOnlyAvailableChanged event, Emitter<CatalogState> emit) async {
    emit(state.copyWith(onlyAvailable: event.value, now: _clock.now()));
    await _preferences.setOnlyAvailable(event.value);
  }

  Future<void> _onFiltersReset(CatalogFiltersReset event, Emitter<CatalogState> emit) async {
    emit(
      state.copyWith(
        query: '',
        category: () => null,
        sort: CatalogSort.name,
        onlyAvailable: false,
        onlyFavorites: false,
      ),
    );
    await _preferences.setCatalogSort(CatalogSort.name);
    await _preferences.setOnlyAvailable(false);
  }
}
