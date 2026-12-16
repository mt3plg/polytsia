import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/data/storage/preferences_store.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_icon.dart';
import '../../core/widgets/brand_switch.dart';
import '../../core/widgets/labels.dart';
import 'bloc/catalog_bloc.dart';

// аркуш фільтрів: зміни одразу йдуть у CatalogBloc, тож сітка під ним оновлюється наживо
Future<void> showCatalogFilters(BuildContext context) => showModalBottomSheet<void>(
  context: context,
  backgroundColor: AppColors.paper,
  showDragHandle: true,
  // без цього аркуш обмежений 9/16 висоти екрана і кнопки не влазять на iPhone
  isScrollControlled: true,
  shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
  builder: (_) => const _FilterSheet(),
);

class _FilterSheet extends StatelessWidget {
  const _FilterSheet();

  @override
  Widget build(BuildContext context) {
    final state = context.watch<CatalogBloc>().state;
    final bloc = context.read<CatalogBloc>();
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(AppSpacing.l, 0, AppSpacing.l, AppSpacing.l),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Фільтри', style: AppTextStyles.section, textAlign: TextAlign.center),
            const SizedBox(height: 18),
            const MonoLabel('Сортування'),
            const SizedBox(height: 8),
            Container(
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppRadius.card),
                border: Border.all(color: AppColors.line),
              ),
              child: Column(
                children: [
                  for (final sort in CatalogSort.values) ...[
                    if (sort.index > 0) const Divider(height: 1, indent: 16, color: AppColors.line),
                    Semantics(
                      selected: state.sort == sort,
                      button: true,
                      child: InkWell(
                        onTap: () => bloc.add(CatalogSortChanged(sort)),
                        child: SizedBox(
                          height: 52,
                          child: Row(
                            children: [
                              const SizedBox(width: 16),
                              Expanded(child: Text(sort.label, style: AppTextStyles.body)),
                              if (state.sort == sort) const AppIcon('check', size: 20, color: AppColors.accent),
                              const SizedBox(width: 16),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),
            SwitchCard(
              icon: const AppIcon('circle-check', size: 22),
              label: 'Лише вільні зараз',
              value: state.onlyAvailable,
              onChanged: (v) => bloc.add(CatalogOnlyAvailableChanged(v)),
            ),
            const SizedBox(height: 8),
            Text(
              'Сортування і цей перемикач запам’ятовуються на пристрої.',
              style: AppTextStyles.small.copyWith(color: AppColors.ink3),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: AppButton(
                    label: 'Скинути',
                    variant: AppButtonVariant.ghost,
                    onPressed: () => bloc.add(const CatalogFiltersReset()),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: AppButton(label: 'Готово', onPressed: () => Navigator.of(context).pop()),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
