part of 'catalog_bloc.dart';

enum CatalogStatus { loading, ready, failure }

class CatalogState extends Equatable {
  const CatalogState({
    required this.now,
    this.status = CatalogStatus.loading,
    this.equipment = const [],
    this.bookings = const [],
    this.categoryList = const [],
    this.query = '',
    this.category,
    this.sort = CatalogSort.name,
    this.onlyAvailable = false,
    this.onlyFavorites = false,
  });

  final CatalogStatus status;

  // увесь каталог, включно зі списаним (його бачить лише лаборант)
  final List<Equipment> equipment;
  final List<Booking> bookings;

  // колекція categories, уже за порядком відображення
  final List<Category> categoryList;
  final DateTime now;
  final String query;
  final String? category;
  final CatalogSort sort;
  final bool onlyAvailable;
  final bool onlyFavorites;

  // те, що бачить звичайний користувач
  List<Equipment> get listed => equipment.where((e) => e.state != EquipmentState.decommissioned).toList();

  // назви категорій у порядку з колекції categories; категорії, яких там ще немає, — у кінці
  List<String> get categories => _ordered(equipment);

  List<String> get listedCategories => _ordered(listed);

  List<String> _ordered(List<Equipment> items) {
    final used = {for (final e in items) e.category};
    return [
      for (final c in categoryList)
        if (used.remove(c.name)) c.name,
      ...used,
    ];
  }

  Category? categoryNamed(String name) => categoryList.where((c) => c.name == name).firstOrNull;

  Equipment? byId(String id) => equipment.where((e) => e.id == id).firstOrNull;

  Availability availabilityOf(Equipment e) => Availability.of(e, bookings, now);

  List<Equipment> get availableNow => listed.where((e) => availabilityOf(e).isFree).toList();

  // скільки фільтрів увімкнено — показуємо на кнопці
  int get activeFilters => (onlyAvailable ? 1 : 0) + (sort != CatalogSort.name ? 1 : 0);

  // результат пошуку, фільтрів і сортування
  List<Equipment> visible(Set<String> favorites) {
    final q = query.trim().toLowerCase();
    final items = listed
        .where((e) => category == null || e.category == category)
        .where((e) => !onlyFavorites || favorites.contains(e.id))
        .where((e) => !onlyAvailable || availabilityOf(e).isFree)
        .where(
          (e) =>
              q.isEmpty ||
              e.name.toLowerCase().contains(q) ||
              e.code.toLowerCase().contains(q) ||
              e.category.toLowerCase().contains(q),
        )
        .toList();
    int byName(Equipment a, Equipment b) => a.name.toLowerCase().compareTo(b.name.toLowerCase());
    switch (sort) {
      case CatalogSort.name:
        items.sort(byName);
      case CatalogSort.category:
        items.sort((a, b) {
          final c = a.category.compareTo(b.category);
          return c != 0 ? c : byName(a, b);
        });
      case CatalogSort.freeFirst:
        items.sort((a, b) {
          final fa = availabilityOf(a).kind.index, fb = availabilityOf(b).kind.index;
          return fa != fb ? fa.compareTo(fb) : byName(a, b);
        });
    }
    return items;
  }

  CatalogState copyWith({
    CatalogStatus? status,
    List<Equipment>? equipment,
    List<Booking>? bookings,
    List<Category>? categoryList,
    DateTime? now,
    String? query,
    String? Function()? category,
    CatalogSort? sort,
    bool? onlyAvailable,
    bool? onlyFavorites,
  }) => CatalogState(
    status: status ?? this.status,
    equipment: equipment ?? this.equipment,
    bookings: bookings ?? this.bookings,
    categoryList: categoryList ?? this.categoryList,
    now: now ?? this.now,
    query: query ?? this.query,
    category: category != null ? category() : this.category,
    sort: sort ?? this.sort,
    onlyAvailable: onlyAvailable ?? this.onlyAvailable,
    onlyFavorites: onlyFavorites ?? this.onlyFavorites,
  );

  @override
  List<Object?> get props => [
    status,
    equipment,
    bookings,
    categoryList,
    now,
    query,
    category,
    sort,
    onlyAvailable,
    onlyFavorites,
  ];
}
