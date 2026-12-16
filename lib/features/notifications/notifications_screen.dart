import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../app/routes.dart';
import '../../core/data/models/models.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/dates.dart';
import '../../core/widgets/app_icon.dart';
import '../../core/widgets/brand_switch.dart';
import '../../core/widgets/labels.dart';
import '../../core/widgets/round_icon_button.dart';
import '../../core/widgets/screen_header.dart';
import '../bookings/bloc/bookings_bloc.dart';
import 'bloc/notifications_bloc.dart';

// сповіщення: сьогодні й раніше, позначити все прочитаним, перемикач push
class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<NotificationsBloc>().state;
    final bloc = context.read<NotificationsBloc>();
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            CompactHeader(
              title: 'Сповіщення',
              trailing: RoundIconButton(
                icon: 'list-checks',
                tooltip: 'Позначити все прочитаним',
                onPressed: state.unread == 0 ? null : () => bloc.add(const NotificationsAllReadRequested()),
              ),
            ),
            Expanded(
              child: CustomScrollView(
                slivers: [
                  if (state.status != NotificationsStatus.ready)
                    const SliverFillRemaining(child: Center(child: CircularProgressIndicator(strokeWidth: 2)))
                  else if (state.items.isEmpty)
                    const SliverFillRemaining(
                      hasScrollBody: false,
                      child: Center(child: Text('Сповіщень поки немає', style: AppTextStyles.secondary)),
                    )
                  else ...[
                    if (state.today.isNotEmpty) ..._section('Сьогодні', state.today, state.now),
                    if (state.earlier.isNotEmpty) ..._section('Раніше', state.earlier, state.now),
                  ],
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(AppSpacing.l, 8, AppSpacing.l, AppSpacing.xl),
                    sliver: SliverToBoxAdapter(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SwitchCard(
                            icon: const AppIcon('bell', size: 22),
                            label: 'Push-сповіщення',
                            value: state.pushEnabled,
                            onChanged: (v) => bloc.add(NotificationsPushToggled(v)),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            state.pushEnabled
                                ? 'Нагадаємо про повернення і рішення щодо заявок.'
                                : 'Push вимкнено, сповіщення лишаються в цьому списку.',
                            style: AppTextStyles.small.copyWith(color: AppColors.ink3),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  static List<Widget> _section(String title, List<AppNotification> items, DateTime now) => [
    SliverPadding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.l + 2, 10, AppSpacing.l, 8),
      sliver: SliverToBoxAdapter(child: MonoLabel(title, size: 12)),
    ),
    SliverPadding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.l, 0, AppSpacing.l, 16),
      sliver: DecoratedSliver(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.pass),
          border: Border.all(color: AppColors.line),
        ),
        sliver: SliverList.separated(
          itemCount: items.length,
          separatorBuilder: (_, _) => const Divider(height: 1, indent: 72, color: AppColors.line),
          itemBuilder: (context, i) => _NotificationRow(item: items[i], now: now),
        ),
      ),
    ),
  ];
}

class _NotificationRow extends StatelessWidget {
  const _NotificationRow({required this.item, required this.now});

  final AppNotification item;
  final DateTime now;

  static (String, Color) _look(NotificationKind k) => switch (k) {
    NotificationKind.reminder => ('clock', AppColors.accent),
    NotificationKind.confirmed => ('circle-check', AppColors.ok),
    NotificationKind.rejected => ('circle-x', AppColors.bad),
    NotificationKind.service => ('wrench', AppColors.warn),
    NotificationKind.info => ('info', AppColors.ink2),
  };

  void _open(BuildContext context) {
    context.read<NotificationsBloc>().add(NotificationOpened(item.id));
    final id = item.bookingId;
    // веде на бронювання, якщо воно ще існує
    if (id != null && context.read<BookingsBloc>().state.byId(id) != null) {
      Navigator.of(context).pushNamed(AppRoutes.booking, arguments: id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final (icon, color) = _look(item.kind);
    final when = Dates.sameDay(item.createdAt, now)
        ? Dates.time(item.createdAt)
        : Dates.weekdaysShort[item.createdAt.weekday - 1].toUpperCase();
    return Semantics(
      button: true,
      label: '${item.read ? '' : 'Нове. '}${item.title}. ${item.body}',
      excludeSemantics: true,
      child: InkWell(
        onTap: () => _open(context),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 16, 16, 16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 48,
                height: 44,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned(
                      left: 4,
                      child: Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(color: color.withValues(alpha: 0.12), shape: BoxShape.circle),
                        child: Center(child: AppIcon(icon, size: 22, color: color)),
                      ),
                    ),
                    if (!item.read)
                      Positioned(
                        left: -2,
                        top: -4,
                        child: Container(
                          width: 10,
                          height: 10,
                          decoration: const BoxDecoration(color: AppColors.accent, shape: BoxShape.circle),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            item.title,
                            style: TextStyle(fontSize: 17, fontWeight: item.read ? FontWeight.w700 : FontWeight.w800),
                          ),
                        ),
                        Text(when, style: AppTextStyles.mono(size: 13, color: AppColors.ink2)),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(item.body, style: const TextStyle(fontSize: 15, height: 1.35, color: AppColors.ink2)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
