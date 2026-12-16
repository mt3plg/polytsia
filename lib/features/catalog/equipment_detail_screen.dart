import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/routes.dart';
import '../../core/data/models/models.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/dates.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_photo.dart';
import '../../core/widgets/coming_soon.dart';
import '../../core/widgets/inventory_tag.dart';
import '../../core/widgets/labels.dart';
import '../../core/widgets/occupancy_bar.dart';
import '../../core/widgets/round_icon_button.dart';
import '../bookings/booking_sheet.dart';
import '../profile/bloc/profile_bloc.dart';
import 'bloc/catalog_bloc.dart';
import 'bloc/favorites_cubit.dart';

// картка обладнання: галерея, характеристики, зайнятість і «Забронювати»
class EquipmentDetailScreen extends StatelessWidget {
  const EquipmentDetailScreen({super.key, required this.equipmentId});

  final String equipmentId;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<CatalogBloc>().state;
    final e = state.byId(equipmentId);
    // позицію могли видалити, поки екран був відкритий
    if (e == null) {
      return Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              const Padding(
                padding: EdgeInsets.all(AppSpacing.l),
                child: Align(alignment: Alignment.centerLeft, child: BackRoundButton()),
              ),
              Expanded(
                child: Center(
                  child: state.status == CatalogStatus.loading
                      ? const CircularProgressIndicator(strokeWidth: 2)
                      : const Text('Цієї позиції вже немає в каталозі', style: AppTextStyles.secondary),
                ),
              ),
            ],
          ),
        ),
      );
    }
    final availability = state.availabilityOf(e);
    final todayBusy = state.bookings
        .where((b) => b.equipmentId == e.id && b.status.isOpen && Dates.sameDay(b.start, state.now))
        .toList();
    return Scaffold(
      body: Column(
        children: [
          Expanded(
            child: CustomScrollView(
              slivers: [
                SliverToBoxAdapter(child: _Gallery(equipment: e)),
                SliverToBoxAdapter(
                  child: Container(
                    transform: Matrix4.translationValues(0, -28, 0),
                    padding: const EdgeInsets.fromLTRB(AppSpacing.l, 22, AppSpacing.l, 0),
                    decoration: const BoxDecoration(
                      color: AppColors.paper,
                      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(child: MonoLabel(e.category, size: 13)),
                            InventoryTag(e.code),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(e.name, style: AppTextStyles.display.copyWith(fontSize: 36)),
                        if (e.summary.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text(e.summary, style: const TextStyle(fontSize: 18, color: AppColors.ink2)),
                        ],
                        const SizedBox(height: 18),
                        _Facts(equipment: e),
                        // фв-6: хто видає річ і відповідає за неї
                        if (e.responsible.isNotEmpty) ...[
                          const SizedBox(height: 10),
                          Text('Відповідальна особа: ${e.responsible}', style: AppTextStyles.small),
                        ],
                        if (e.kit.isNotEmpty) ...[
                          const SizedBox(height: 22),
                          const MonoLabel('У комплекті', size: 12),
                          const SizedBox(height: 10),
                          Wrap(spacing: 8, runSpacing: 8, children: [for (final k in e.kit) _KitChip(k)]),
                        ],
                        const SizedBox(height: 24),
                        Row(
                          children: [
                            const Expanded(child: MonoLabel('Сьогодні', size: 12)),
                            TextButton(
                              onPressed: () => _showWeek(context, e, state),
                              style: TextButton.styleFrom(foregroundColor: AppColors.ink2, padding: EdgeInsets.zero),
                              child: const Text(
                                'Тиждень ›',
                                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        OccupancyBar(day: state.now, busy: todayBusy),
                        const SizedBox(height: 24),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          _BookBar(equipment: e, availability: availability, now: state.now),
        ],
      ),
    );
  }

  // зайнятість на 7 днів у окремому аркуші
  void _showWeek(BuildContext context, Equipment e, CatalogState state) {
    final first = Dates.dateOnly(state.now);
    final days = [for (var i = 0; i < 7; i++) DateTime(first.year, first.month, first.day + i)];
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.paper,
      showDragHandle: true,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(AppSpacing.l, 0, AppSpacing.l, AppSpacing.l),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('${e.name} · тиждень', style: AppTextStyles.section, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              for (final d in days) ...[
                MonoLabel(Dates.relativeDay(d, state.now)),
                const SizedBox(height: 4),
                OccupancyBar(
                  day: d,
                  height: 28,
                  showScale: d == days.last,
                  busy: state.bookings
                      .where((b) => b.equipmentId == e.id && b.status.isOpen && Dates.sameDay(b.start, d))
                      .toList(),
                ),
                const SizedBox(height: 10),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Gallery extends StatefulWidget {
  const _Gallery({required this.equipment});

  final Equipment equipment;

  @override
  State<_Gallery> createState() => _GalleryState();
}

// номер фото — ефемерний стан: потрібен лише цьому віджету, тож вистачає setState
class _GalleryState extends State<_Gallery> {
  int _page = 0;

  @override
  Widget build(BuildContext context) {
    final e = widget.equipment;
    // без фото — одна сторінка з ілюстрацією на кольоровому тлі, як у каталозі
    final photos = e.photos;
    final pages = photos.isEmpty ? 1 : photos.length;
    final page = _page.clamp(0, pages - 1);
    final illustration = Padding(
      padding: const EdgeInsets.fromLTRB(70, 110, 70, 80),
      child: SvgPicture.asset('assets/illustrations/${e.illustration}.svg'),
    );
    final isAdmin = context.select((ProfileBloc b) => b.state.isAdmin);
    final favorite = context.select((FavoritesCubit c) => c.state.contains(e.id));
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      height: 400,
      color: e.background,
      child: Stack(
        children: [
          PageView.builder(
            itemCount: pages,
            onPageChanged: (i) => setState(() => _page = i),
            itemBuilder: (_, i) => Semantics(
              label: 'Фото ${i + 1} з $pages',
              image: true,
              // повне фото з firebase storage, кешується на пристрої після першого перегляду
              child: photos.isEmpty
                  ? illustration
                  : AppPhoto(photos[i].url, placeholder: illustration, cacheWidth: 1200),
            ),
          ),
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.l, vertical: AppSpacing.s),
              child: Row(
                children: [
                  const BackRoundButton(),
                  const Spacer(),
                  RoundIconButton(
                    icon: favorite ? 'heart-filled' : 'heart',
                    iconColor: favorite ? AppColors.accent : null,
                    tooltip: favorite ? 'Прибрати з обраного' : 'В обране',
                    onPressed: () => context.read<FavoritesCubit>().toggle(e.id),
                  ),
                  const SizedBox(width: 10),
                  RoundIconButton(icon: 'ellipsis', tooltip: 'Ще', onPressed: () => _more(context, e, isAdmin)),
                ],
              ),
            ),
          ),
          if (pages > 1)
            Positioned(
              left: 0,
              right: 0,
              bottom: 44,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < pages; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: i == page ? AppColors.ink : AppColors.ink3,
                        shape: BoxShape.circle,
                      ),
                    ),
                ],
              ),
            ),
          Positioned(
            right: AppSpacing.l,
            bottom: 36,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              decoration: BoxDecoration(
                color: AppColors.ink.withValues(alpha: 0.8),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                '${page + 1} / $pages',
                style: AppTextStyles.mono(size: 13, color: Colors.white, weight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _more(BuildContext context, Equipment e, bool isAdmin) async {
    final choice = await showCupertinoModalPopup<String>(
      context: context,
      builder: (ctx) => CupertinoActionSheet(
        title: Text(e.name),
        actions: [
          if (isAdmin)
            CupertinoActionSheetAction(onPressed: () => Navigator.pop(ctx, 'edit'), child: const Text('Редагувати')),
          CupertinoActionSheetAction(onPressed: () => Navigator.pop(ctx, 'share'), child: const Text('Поділитися')),
        ],
        cancelButton: CupertinoActionSheetAction(
          isDefaultAction: true,
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Скасувати'),
        ),
      ),
    );
    if (!context.mounted) return;
    if (choice == 'edit') Navigator.of(context).pushNamed(AppRoutes.adminEquipmentEdit, arguments: e.id);
    // кнопка «поділитися» потребує сторонньої бібліотеки — на цьому етапі не обов’язкова
    if (choice == 'share') showComingSoon(context, 'Поділитися');
  }
}

class _Facts extends StatelessWidget {
  const _Facts({required this.equipment});

  final Equipment equipment;

  @override
  Widget build(BuildContext context) {
    final items = [
      ('Видача', equipment.room),
      ('Термін', 'до ${Dates.days(equipment.maxDays)}'),
      ('Стан', equipment.condition),
    ];
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.pass),
        border: Border.all(color: AppColors.line),
      ),
      child: IntrinsicHeight(
        child: Row(
          children: [
            for (var i = 0; i < items.length; i++) ...[
              if (i > 0) const VerticalDivider(width: 1, color: AppColors.line),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      MonoLabel(items[i].$1, size: 11),
                      const SizedBox(height: 6),
                      // одне слово не переноситься по складах: замість цього трохи зменшується
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          items[i].$2,
                          maxLines: 1,
                          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _KitChip extends StatelessWidget {
  const _KitChip(this.label);

  final String label;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: AppColors.line),
    ),
    child: Text(label, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
  );
}

// нижня панель: чи вільно зараз і головна дія
class _BookBar extends StatelessWidget {
  const _BookBar({required this.equipment, required this.availability, required this.now});

  final Equipment equipment;
  final Availability availability;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final (title, subtitle, color) = switch (availability.kind) {
      AvailabilityKind.free => (
        'Вільно зараз',
        availability.until == null ? 'до кінця дня' : 'до ${Dates.time(availability.until!)} сьогодні',
        AppColors.ok,
      ),
      AvailabilityKind.busy => (
        'Зайнято',
        'до ${Dates.relativeDay(availability.until!, now)}, ${Dates.time(availability.until!)}',
        AppColors.warn,
      ),
      AvailabilityKind.service => (
        'Сервіс',
        availability.until == null ? 'дата невідома' : 'до ${Dates.dayMonth(availability.until!)}',
        AppColors.bad,
      ),
      AvailabilityKind.decommissioned => ('Списано', 'недоступне', AppColors.ink3),
    };
    final canBook = equipment.state == EquipmentState.available;
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.line)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(AppSpacing.l, 14, AppSpacing.l, 10),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    StatusDot(title, color: color, size: 15),
                    const SizedBox(height: 2),
                    Text(subtitle, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                  ],
                ),
              ),
              SizedBox(
                width: 190,
                child: AppButton(
                  label: 'Забронювати',
                  variant: AppButtonVariant.accent,
                  onPressed: canBook ? () => showBookingSheet(context, equipment: equipment) : null,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
