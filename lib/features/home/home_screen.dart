import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../app/routes.dart';
import '../../core/data/models/models.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/scan_codes.dart';
import '../../core/utils/dates.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/codes.dart';
import '../../core/widgets/equipment_card.dart';
import '../../core/widgets/equipment_illustration.dart';
import '../../core/widgets/labels.dart';
import '../../core/widgets/pass_card.dart';
import '../../core/widgets/polytsia_logo.dart';
import '../../core/widgets/round_icon_button.dart';
import '../auth/bloc/auth_bloc.dart';
import '../bookings/bloc/bookings_bloc.dart';
import '../catalog/bloc/catalog_bloc.dart';
import '../catalog/bloc/favorites_cubit.dart';
import '../notifications/bloc/notifications_bloc.dart';

// головна: зведення з кількох блоків — сеанс, бронювання, каталог, сповіщення
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.onOpenCatalog, required this.onOpenBookings});

  final VoidCallback onOpenCatalog;
  final VoidCallback onOpenBookings;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(AppSpacing.l, AppSpacing.s, AppSpacing.l, AppSpacing.tabBarInset),
        children: [
          Row(
            children: [
              const PolytsiaLogo(size: 38),
              const Spacer(),
              // крапка лише коли є непрочитані; select перебудовує кнопку тільки при зміні лічильника
              Builder(
                builder: (context) {
                  final unread = context.select((NotificationsBloc b) => b.state.unread);
                  return RoundIconButton(
                    icon: 'bell',
                    showDot: unread > 0,
                    tooltip: unread > 0 ? 'Сповіщення: $unread нових' : 'Сповіщення',
                    onPressed: () => Navigator.of(context).pushNamed(AppRoutes.notifications),
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: 20),
          Builder(builder: (context) => MonoLabel(_today(context.select((BookingsBloc b) => b.state.now)))),
          const SizedBox(height: 4),
          BlocBuilder<AuthBloc, AuthState>(
            buildWhen: (a, b) => a.user?.firstName != b.user?.firstName,
            builder: (_, s) => Text('Привіт, ${s.user?.firstName ?? 'друже'}', style: AppTextStyles.title),
          ),
          const SizedBox(height: 18),
          _ActiveBooking(onFind: onOpenCatalog),
          const SizedBox(height: 28),
          _AvailableNow(onOpenCatalog: onOpenCatalog),
          const SizedBox(height: 28),
          _ThisWeek(onOpenBookings: onOpenBookings),
        ],
      ),
    );
  }

  static String _today(DateTime d) => '${Dates.weekdays[d.weekday - 1]}, ${Dates.dayMonth(d)}';
}

class _ActiveBooking extends StatelessWidget {
  const _ActiveBooking({required this.onFind});

  final VoidCallback onFind;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<BookingsBloc, BookingsState>(
      builder: (context, state) {
        if (state.status != BookingsStatus.ready) {
          return const SizedBox(height: 180, child: Center(child: CircularProgressIndicator(strokeWidth: 2)));
        }
        final b = state.current;
        if (b == null) return _EmptyPass(onFind: onFind);
        final e = state.equipmentOf(b);
        final overdue = b.isOverdue(state.now);
        return Semantics(
          button: true,
          label: 'Активне бронювання ${e.name}',
          child: GestureDetector(
            onTap: () => Navigator.of(context).pushNamed(AppRoutes.booking, arguments: b.id),
            child: PassCard(
              top: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        MonoLabel(
                          b.status == BookingStatus.issued ? 'Активне бронювання' : 'Можна забирати',
                          color: AppColors.onInkMuted,
                        ),
                        const SizedBox(height: 8),
                        Text(e.name, style: AppTextStyles.title.copyWith(fontSize: 24, color: Colors.white)),
                        const SizedBox(height: 4),
                        Text(
                          '${e.category} · ${e.room}',
                          style: const TextStyle(fontSize: 14, color: Color(0xFFB9B5AD)),
                        ),
                      ],
                    ),
                  ),
                  EquipmentIllustration(kind: e.illustration, background: e.background, photoUrl: e.cover?.thumbUrl),
                ],
              ),
              bottom: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const MonoLabel('Повернути до', color: AppColors.onInkMuted),
                        const SizedBox(height: 4),
                        Wrap(
                          crossAxisAlignment: WrapCrossAlignment.end,
                          spacing: 10,
                          children: [
                            Text(Dates.time(b.end), style: AppTextStyles.title.copyWith(color: Colors.white)),
                            Padding(
                              padding: const EdgeInsets.only(bottom: 5),
                              child: Text(
                                Dates.remaining(b.end, state.now),
                                style: TextStyle(
                                  color: overdue ? AppColors.bad : AppColors.accent,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  QrCodeMark(data: ScanCodes.booking(b.id)),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

// коли нічого не взято — замість пропуска підказка, що робити
class _EmptyPass extends StatelessWidget {
  const _EmptyPass({required this.onFind});

  final VoidCallback onFind;

  @override
  Widget build(BuildContext context) => PassCard(
    top: const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        MonoLabel('Активне бронювання', color: AppColors.onInkMuted),
        SizedBox(height: 8),
        Text(
          'Зараз у вас нічого немає',
          style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800),
        ),
      ],
    ),
    bottom: AppButton(label: 'Знайти обладнання', icon: 'search', variant: AppButtonVariant.accent, onPressed: onFind),
  );
}

class _AvailableNow extends StatelessWidget {
  const _AvailableNow({required this.onOpenCatalog});

  final VoidCallback onOpenCatalog;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<CatalogBloc>().state;
    final favorites = context.watch<FavoritesCubit>().state;
    final items = state.availableNow;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SectionTitle(title: 'Вільне зараз', action: 'Усі ${state.listed.length}', onAction: onOpenCatalog),
        const SizedBox(height: 12),
        if (state.status == CatalogStatus.loading)
          const SizedBox(height: 248, child: Center(child: CircularProgressIndicator(strokeWidth: 2)))
        else if (items.isEmpty)
          const _Hint('Усе обладнання зараз зайняте')
        else
          SizedBox(
            height: 248,
            // ListView.separated будує картки ліниво, коли вони заїжджають на екран
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              clipBehavior: Clip.none,
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(width: 12),
              itemBuilder: (context, i) => EquipmentCard(
                equipment: items[i],
                availability: state.availabilityOf(items[i]),
                now: state.now,
                favorite: favorites.contains(items[i].id),
                onTap: () => Navigator.of(context).pushNamed(AppRoutes.equipment, arguments: items[i].id),
              ),
            ),
          ),
      ],
    );
  }
}

class _ThisWeek extends StatelessWidget {
  const _ThisWeek({required this.onOpenBookings});

  final VoidCallback onOpenBookings;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<BookingsBloc>().state;
    final items = state.thisWeek;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SectionTitle(title: 'Цього тижня', action: 'Усі', onAction: onOpenBookings),
        const SizedBox(height: 12),
        if (items.isEmpty && state.status == BookingsStatus.ready)
          const _Hint('Найближчих бронювань немає')
        else
          for (final b in items) ...[
            BookingTile(
              booking: b,
              equipment: state.equipmentOf(b),
              now: state.now,
              onTap: () => Navigator.of(context).pushNamed(AppRoutes.booking, arguments: b.id),
            ),
            const SizedBox(height: 10),
          ],
      ],
    );
  }
}

class _Hint extends StatelessWidget {
  const _Hint(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 16),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: AppColors.line),
    ),
    child: Text(text, textAlign: TextAlign.center, style: AppTextStyles.secondary),
  );
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title, this.action, this.onAction});

  final String title;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(child: Text(title, style: AppTextStyles.section)),
      if (action != null)
        TextButton(
          onPressed: onAction,
          style: TextButton.styleFrom(foregroundColor: AppColors.ink2, padding: EdgeInsets.zero),
          child: Text(action!, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
        ),
    ],
  );
}
