import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../app/routes.dart';
import '../../core/data/models/models.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/dates.dart';
import '../../core/widgets/app_icon.dart';
import '../../core/widgets/equipment_illustration.dart';
import '../../core/widgets/labels.dart';
import '../../core/widgets/pass_card.dart';
import '../../core/widgets/round_icon_button.dart';
import '../../core/widgets/screen_header.dart';
import '../../core/widgets/segment_tabs.dart';
import '../../core/widgets/status_style.dart';
import 'bloc/bookings_bloc.dart';
import 'booking_actions.dart';
import 'booking_sheet.dart';

// мої бронювання за вкладками. дані — з BookingsBloc, обрана вкладка — ефемерний стан екрана
class BookingsScreen extends StatefulWidget {
  const BookingsScreen({super.key, required this.onNewBooking});

  // нове бронювання починається з вибору речі в каталозі
  final VoidCallback onNewBooking;

  @override
  State<BookingsScreen> createState() => _BookingsScreenState();
}

class _BookingsScreenState extends State<BookingsScreen> {
  BookingSegment _segment = BookingSegment.active;

  static String _overline(BookingsState s) {
    String n(int v, String one, String few, String many) {
      final m10 = v % 10, m100 = v % 100;
      if (m10 == 1 && m100 != 11) return '$v $one';
      if (m10 >= 2 && m10 <= 4 && (m100 < 12 || m100 > 14)) return '$v $few';
      return '$v $many';
    }

    return '${n(s.activeCount, 'активне', 'активні', 'активних')} · '
        '${n(s.upcomingCount, 'заплановане', 'заплановані', 'запланованих')}';
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<BookingsBloc>().state;
    final items = state.segment(_segment);
    return SafeArea(
      bottom: false,
      child: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.l, AppSpacing.s, AppSpacing.l, 0),
            sliver: SliverList.list(
              children: [
                LargeHeader(
                  title: 'Бронювання',
                  overline: _overline(state),
                  trailing: RoundIconButton(
                    icon: 'calendar-plus',
                    tooltip: 'Нове бронювання',
                    onPressed: widget.onNewBooking,
                  ),
                ),
                const SizedBox(height: 14),
                SegmentTabs(
                  labels: [for (final s in BookingSegment.values) s.label],
                  index: _segment.index,
                  badges: {BookingSegment.active.index: state.activeCount},
                  onChanged: (i) => setState(() => _segment = BookingSegment.values[i]),
                ),
                const SizedBox(height: 18),
              ],
            ),
          ),
          if (state.status != BookingsStatus.ready)
            const SliverFillRemaining(
              hasScrollBody: false,
              child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
            )
          else if (items.isEmpty)
            SliverToBoxAdapter(
              child: _Empty(segment: _segment, onNew: widget.onNewBooking),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.l, 0, AppSpacing.l, AppSpacing.tabBarInset),
              // SliverList.separated будує лише ті пропуски, що видно
              sliver: SliverList.separated(
                itemCount: items.length,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (context, i) => BookingPass(
                  booking: items[i],
                  equipment: state.equipmentOf(items[i]),
                  now: state.now,
                  dark: _segment == BookingSegment.active,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty({required this.segment, required this.onNew});

  final BookingSegment segment;
  final VoidCallback onNew;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(AppSpacing.l, 40, AppSpacing.l, 0),
    child: Column(
      children: [
        const AppIcon('calendar', size: 40, color: AppColors.ink3),
        const SizedBox(height: 12),
        Text(switch (segment) {
          BookingSegment.active => 'Зараз нічого не взято',
          BookingSegment.upcoming => 'Запланованих бронювань немає',
          BookingSegment.history => 'Історія порожня',
        }, style: AppTextStyles.secondary),
        if (segment != BookingSegment.history)
          TextButton(onPressed: onNew, child: const Text('Знайти обладнання в каталозі')),
      ],
    ),
  );
}

// пропуск-бронювання: зверху річ і статус, під перфорацією — час і дія
class BookingPass extends StatelessWidget {
  const BookingPass({super.key, required this.booking, required this.equipment, required this.now, this.dark = false});

  final Booking booking;
  final Equipment equipment;
  final DateTime now;
  final bool dark;

  bool get _editable =>
      (booking.status == BookingStatus.pending || booking.status == BookingStatus.confirmed) &&
      booking.end.isAfter(now);

  Future<void> _menu(BuildContext context) async {
    final choice = await showCupertinoModalPopup<String>(
      context: context,
      builder: (ctx) => CupertinoActionSheet(
        title: Text(equipment.name),
        message: Text('${Dates.weekdayDayMonth(booking.start)} · ${Dates.range(booking.start, booking.end)}'),
        actions: [
          CupertinoActionSheetAction(onPressed: () => Navigator.pop(ctx, 'edit'), child: const Text('Змінити час')),
          CupertinoActionSheetAction(
            isDestructiveAction: true,
            onPressed: () => Navigator.pop(ctx, 'cancel'),
            child: const Text('Скасувати бронювання'),
          ),
        ],
        cancelButton: CupertinoActionSheetAction(
          isDefaultAction: true,
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Закрити'),
        ),
      ),
    );
    if (!context.mounted) return;
    if (choice == 'edit') await showBookingSheet(context, equipment: equipment, editing: booking);
    if (choice == 'cancel' && context.mounted) await confirmCancelBooking(context, booking, equipment);
  }

  @override
  Widget build(BuildContext context) {
    final b = booking;
    final fg = dark ? Colors.white : AppColors.ink;
    final sub = dark ? AppColors.onInkMuted : AppColors.ink2;
    final overdue = b.isOverdue(now);
    return Semantics(
      button: true,
      label: '${equipment.name}, ${b.status.label}, ${Dates.relativeDay(b.start, now)} ${Dates.range(b.start, b.end)}',
      child: GestureDetector(
        onTap: () => Navigator.of(context).pushNamed(AppRoutes.booking, arguments: b.id),
        child: PassCard(
          dark: dark,
          top: Row(
            children: [
              EquipmentIllustration(
                kind: equipment.illustration,
                background: equipment.background,
                photoUrl: equipment.cover?.thumbUrl,
                size: 52,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      equipment.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: fg, fontSize: 18, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${equipment.category} · ${equipment.code}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.mono(size: 12, color: sub).copyWith(letterSpacing: 0),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              StatusStamp(
                overdue ? 'Прострочено' : b.status.label,
                color: overdue ? AppColors.bad : bookingStatusColor(b.status),
              ),
            ],
          ),
          bottom: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    MonoLabel(Dates.relativeDay(b.start, now), color: sub),
                    const SizedBox(height: 4),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        Dates.range(b.start, b.end),
                        style: TextStyle(color: fg, fontSize: 22, fontWeight: FontWeight.w800),
                      ),
                    ),
                  ],
                ),
              ),
              if (dark && b.status.isOpen)
                _PillButton(icon: 'qr-code', label: 'QR-код', onTap: () => showBookingQr(context, b, equipment, now))
              else if (_editable)
                RoundIconButton(icon: 'ellipsis', tooltip: 'Дії', onPressed: () => _menu(context)),
            ],
          ),
        ),
      ),
    );
  }
}

class _PillButton extends StatelessWidget {
  const _PillButton({required this.icon, required this.label, required this.onTap});

  final String icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: const Color(0xFFE9E6E0),
    shape: const StadiumBorder(),
    child: InkWell(
      customBorder: const StadiumBorder(),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppIcon(icon, size: 20),
            const SizedBox(width: 8),
            Text(label, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          ],
        ),
      ),
    ),
  );
}
