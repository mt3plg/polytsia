import 'package:flutter/material.dart';

import '../../core/data/mock_data.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/app_icon.dart';
import '../../core/widgets/coming_soon.dart';
import '../../core/widgets/equipment_card.dart';
import '../../core/widgets/labels.dart';
import '../../core/widgets/round_icon_button.dart';
import '../../core/widgets/screen_header.dart';

// каталог: пошук за назвою чи інв. номером і фільтр по категорії
class CatalogScreen extends StatefulWidget {
  const CatalogScreen({super.key});

  @override
  State<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends State<CatalogScreen> {
  String? _category;
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final categories = {for (final e in MockData.catalog) e.category}.toList();
    final q = _query.trim().toLowerCase();
    final items = MockData.catalog
        .where((e) => _category == null || e.category == _category)
        .where((e) => q.isEmpty || e.name.toLowerCase().contains(q) || e.code.toLowerCase().contains(q))
        .toList();
    return SafeArea(
      bottom: false,
      child: CustomScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.l, AppSpacing.s, AppSpacing.l, 0),
            sliver: SliverList.list(
              children: [
                LargeHeader(
                  title: 'Каталог',
                  overline: 'Кафедра ПЗ · ${MockData.catalog.length} позицій',
                  trailing: RoundIconButton(
                    icon: 'sliders-horizontal',
                    tooltip: 'Фільтри',
                    onPressed: () => showComingSoon(context, 'Фільтри'),
                  ),
                ),
                const SizedBox(height: 16),
                _SearchField(
                  onChanged: (v) => setState(() => _query = v),
                  onScan: () => showComingSoon(context, 'Сканування QR'),
                ),
                const SizedBox(height: 14),
              ],
            ),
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
          if (items.isEmpty)
            const SliverPadding(
              padding: EdgeInsets.fromLTRB(AppSpacing.l, 40, AppSpacing.l, AppSpacing.tabBarInset),
              sliver: SliverToBoxAdapter(
                child: Text(
                  'Нічого не знайдено',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.ink3, fontSize: 15),
                ),
              ),
            )
          else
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
  const _SearchField({required this.onChanged, required this.onScan});

  final ValueChanged<String> onChanged;
  final VoidCallback onScan;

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
        Expanded(
          child: TextField(
            onChanged: onChanged,
            textInputAction: TextInputAction.search,
            decoration: const InputDecoration(
              hintText: 'Назва або інв. номер',
              hintStyle: TextStyle(color: AppColors.ink3),
              border: InputBorder.none,
              isCollapsed: true,
            ),
          ),
        ),
        Tooltip(
          message: 'Сканувати QR',
          triggerMode: TooltipTriggerMode.longPress,
          child: GestureDetector(
            onTap: onScan,
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(color: AppColors.ink, borderRadius: BorderRadius.circular(12)),
              child: const Center(child: AppIcon('qr-code', size: 20, color: Colors.white)),
            ),
          ),
        ),
      ],
    ),
  );
}
