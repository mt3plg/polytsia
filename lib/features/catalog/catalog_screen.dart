import 'package:flutter/material.dart';

import '../../core/data/mock_data.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/app_icon.dart';
import '../../core/widgets/equipment_card.dart';
import '../../core/widgets/labels.dart';
import '../../core/widgets/round_icon_button.dart';
import '../../core/widgets/screen_header.dart';

/// Каталог (ФВ-5) — статична версія: сітка обладнання з фільтром за категорією.
class CatalogScreen extends StatefulWidget {
  const CatalogScreen({super.key});

  @override
  State<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends State<CatalogScreen> {
  String? _category;

  @override
  Widget build(BuildContext context) {
    final categories = {for (final e in MockData.catalog) e.category}.toList();
    final items = _category == null ? MockData.catalog : MockData.catalog.where((e) => e.category == _category).toList();
    return SafeArea(
      bottom: false,
      child: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.l, AppSpacing.s, AppSpacing.l, 0),
            sliver: SliverList.list(children: [
              LargeHeader(
                title: 'Каталог',
                overline: 'Кафедра ПЗ · ${MockData.catalog.length} позицій',
                trailing: RoundIconButton(icon: 'sliders-horizontal', tooltip: 'Фільтри', onPressed: () {}),
              ),
              const SizedBox(height: 16),
              const _SearchField(),
              const SizedBox(height: 14),
            ]),
          ),
          SliverToBoxAdapter(
            child: SizedBox(
              height: 40,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.l),
                children: [
                  ChoicePill(label: 'Усі', selected: _category == null, onTap: () => setState(() => _category = null)),
                  for (final c in categories) ...[
                    const SizedBox(width: 8),
                    ChoicePill(label: c, selected: _category == c, onTap: () => setState(() => _category = c)),
                  ],
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.l, 18, AppSpacing.l, AppSpacing.tabBarInset),
            sliver: SliverLayoutBuilder(
              builder: (context, constraints) {
                final w = (constraints.crossAxisExtent - 12) / 2;
                return SliverGrid.builder(
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    mainAxisExtent: w + 102,
                  ),
                  itemCount: items.length,
                  itemBuilder: (_, i) => EquipmentCard(equipment: items[i], width: w),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField();

  @override
  Widget build(BuildContext context) => Container(
        height: 50,
        padding: const EdgeInsets.only(left: 14, right: 7),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.line),
        ),
        child: Row(
          children: [
            const AppIcon('search', size: 20, color: AppColors.ink2),
            const SizedBox(width: 10),
            const Expanded(
              child: TextField(
                decoration: InputDecoration(
                  hintText: 'Назва або інв. номер',
                  hintStyle: TextStyle(color: AppColors.ink3),
                  border: InputBorder.none,
                  isCollapsed: true,
                ),
              ),
            ),
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(color: AppColors.ink, borderRadius: BorderRadius.circular(12)),
              child: const Center(child: AppIcon('qr-code', size: 20, color: Colors.white)),
            ),
          ],
        ),
      );
}
