part of 'catalog_bloc.dart';

sealed class CatalogEvent {
  const CatalogEvent();
}

final class CatalogSubscriptionRequested extends CatalogEvent {
  const CatalogSubscriptionRequested();
}

final class CatalogQueryChanged extends CatalogEvent {
  const CatalogQueryChanged(this.query);

  final String query;
}

// null — усі категорії
final class CatalogCategorySelected extends CatalogEvent {
  const CatalogCategorySelected(this.category);

  final String? category;
}

final class CatalogSortChanged extends CatalogEvent {
  const CatalogSortChanged(this.sort);

  final CatalogSort sort;
}

final class CatalogOnlyAvailableChanged extends CatalogEvent {
  const CatalogOnlyAvailableChanged(this.value);

  final bool value;
}

final class CatalogFavoritesOnlyChanged extends CatalogEvent {
  const CatalogFavoritesOnlyChanged(this.value);

  final bool value;
}

final class CatalogFiltersReset extends CatalogEvent {
  const CatalogFiltersReset();
}

// перерахувати доступність на поточний час (повернулись у застосунок, потягнули список)
final class CatalogClockTicked extends CatalogEvent {
  const CatalogClockTicked();
}
