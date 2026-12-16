import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../app/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/scan_codes.dart';
import '../../core/widgets/app_icon.dart';
import '../../core/widgets/equipment_card.dart';
import '../../core/widgets/labels.dart';
import '../../core/widgets/notice.dart';
import '../../core/widgets/round_icon_button.dart';
import '../../core/widgets/screen_header.dart';
import '../scanner/scan_screen.dart';
import 'bloc/catalog_bloc.dart';
import 'bloc/favorites_cubit.dart';
import 'catalog_filter_sheet.dart';

// каталог: пошук, категорії, обране, фільтри й сортування — усе в CatalogBloc, екран лише показує
class CatalogScreen extends StatelessWidget {
  const CatalogScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<CatalogBloc>().state;
    final favorites = context.watch<FavoritesCubit>().state;
    final bloc = context.read<CatalogBloc>();
    final items = state.visible(favorites.ids);
    return SafeArea(
      bottom: false,
      // CustomScrollView: шапка, пошук, чипи і сітка прокручуються разом
      child: CustomScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.l, AppSpacing.s, AppSpacing.l, 0),
            sliver: SliverList.list(
              children: [
                LargeHeader(
                  title: 'Каталог',
                  overline: 'Кафедра ПЗ · ${state.listed.length} позицій',
                  trailing: RoundIconButton(
                    icon: 'sliders-horizontal',
                    tooltip: state.activeFilters > 0 ? 'Фільтри: ${state.activeFilters}' : 'Фільтри',
                    showDot: state.activeFilters > 0,
                    onPressed: () => showCatalogFilters(context),
                  ),
                ),
                const SizedBox(height: 16),
                _SearchField(
                  initial: state.query,
                  onChanged: (v) => bloc.add(CatalogQueryChanged(v)),
                  // фв-5: штрихкод інвентарної бірки відкриває картку обладнання
                  onScan: () => _scan(context),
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
                  ChoicePill(
                    label: 'Усі',
                    selected: state.category == null && !state.onlyFavorites,
                    onTap: () => bloc
                      ..add(const CatalogCategorySelected(null))
                      ..add(const CatalogFavoritesOnlyChanged(false)),
                  ),
                  const SizedBox(width: 8),
                  ChoicePill(
                    label: '♥ Обране',
                    selected: state.onlyFavorites,
                    onTap: () => bloc.add(CatalogFavoritesOnlyChanged(!state.onlyFavorites)),
                  ),
                  for (final c in state.listedCategories) ...[
                    const SizedBox(width: 8),
                    ChoicePill(
                      label: c,
                      selected: state.category == c,
                      onTap: () => bloc.add(CatalogCategorySelected(state.category == c ? null : c)),
                    ),
                  ],
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.l, 14, AppSpacing.l, 0),
            sliver: SliverToBoxAdapter(
              child: Row(
                children: [MonoLabel('Знайдено: ${items.length}'), const Spacer(), MonoLabel(state.sort.label)],
              ),
            ),
          ),
          if (state.status == CatalogStatus.loading)
            const SliverFillRemaining(
              hasScrollBody: false,
              child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
            )
          else if (items.isEmpty)
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.l, 40, AppSpacing.l, AppSpacing.tabBarInset),
              sliver: SliverToBoxAdapter(
                child: Column(
                  children: [
                    Text(
                      state.onlyFavorites && favorites.ids.isEmpty ? 'В обраному поки порожньо' : 'Нічого не знайдено',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: AppColors.ink3, fontSize: 15),
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: () => bloc.add(const CatalogFiltersReset()),
                      child: const Text('Скинути фільтри'),
                    ),
                  ],
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.l, 12, AppSpacing.l, AppSpacing.tabBarInset),
              sliver: SliverLayoutBuilder(
                builder: (context, constraints) {
                  final w = (constraints.crossAxisExtent - 12) / 2;
                  // SliverGrid.builder створює лише видимі картки
                  return SliverGrid.builder(
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      mainAxisExtent: w + 102,
                    ),
                    itemCount: items.length,
                    itemBuilder: (context, i) => EquipmentCard(
                      equipment: items[i],
                      availability: state.availabilityOf(items[i]),
                      now: state.now,
                      width: w,
                      favorite: favorites.contains(items[i].id),
                      onTap: () => Navigator.of(context).pushNamed(AppRoutes.equipment, arguments: items[i].id),
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}

class _SearchField extends StatefulWidget {
  const _SearchField({required this.initial, required this.onChanged, required this.onScan});

  final String initial;
  final ValueChanged<String> onChanged;
  final VoidCallback onScan;

  @override
  State<_SearchField> createState() => _SearchFieldState();
}

class _SearchFieldState extends State<_SearchField> {
  late final _controller = TextEditingController(text: widget.initial);

  @override
  void initState() {
    super.initState();
    // кнопка очищення з’являється, щойно є текст
    _controller.addListener(() => setState(() {}));
  }

  @override
  void didUpdateWidget(_SearchField old) {
    super.didUpdateWidget(old);
    // «скинути фільтри» очищає і поле
    if (widget.initial.isEmpty && _controller.text.isNotEmpty) _controller.clear();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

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
            controller: _controller,
            onChanged: widget.onChanged,
            textInputAction: TextInputAction.search,
            decoration: const InputDecoration(
              hintText: 'Назва або інв. номер',
              hintStyle: TextStyle(color: AppColors.ink3),
              border: InputBorder.none,
              isCollapsed: true,
            ),
          ),
        ),
        if (_controller.text.isNotEmpty)
          IconButton(
            tooltip: 'Очистити',
            onPressed: () {
              _controller.clear();
              widget.onChanged('');
            },
            icon: const AppIcon('x', size: 18, color: AppColors.ink3),
          ),
        Tooltip(
          message: 'Сканувати бірку',
          triggerMode: TooltipTriggerMode.longPress,
          child: GestureDetector(
            onTap: widget.onScan,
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

// інвентарний номер з бірки → картка цієї речі
Future<void> _scan(BuildContext context) async {
  final raw = await ScanScreen.open(
    context,
    title: 'Інвентарна бірка',
    hint: 'Наведіть камеру на штрихкод бірки',
    manualLabel: 'Інвентарний номер',
  );
  if (raw == null || !context.mounted) return;
  final code = ScanCodes.inventory(raw);
  final found = context.read<CatalogBloc>().state.listed.where((e) => e.code == code).firstOrNull;
  if (found == null) return showNotice(context, 'Обладнання з номером $code немає в каталозі', error: true);
  await Navigator.of(context).pushNamed(AppRoutes.equipment, arguments: found.id);
}
