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
import '../../core/widgets/app_icon.dart';
import '../../core/widgets/codes.dart';
import '../../core/widgets/equipment_illustration.dart';
import '../../core/widgets/labels.dart';
import '../../core/widgets/occupancy_bar.dart';
import '../../core/widgets/pass_card.dart';
import '../../core/widgets/screen_header.dart';
import '../../core/widgets/status_style.dart';
import 'bloc/bookings_bloc.dart';
import 'booking_actions.dart';
import 'booking_sheet.dart';

// перегляд одного бронювання: пропуск з QR, подробиці і дії залежно від статусу
class BookingDetailScreen extends StatelessWidget {
  const BookingDetailScreen({super.key, required this.bookingId});

  final String bookingId;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<BookingsBloc>().state;
    final b = state.byId(bookingId);
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const CompactHeader(title: 'Бронювання'),
            Expanded(
              child: b == null
                  ? Center(
                      child: state.status == BookingsStatus.ready
                          ? const Text('Бронювання не знайдено', style: AppTextStyles.secondary)
                          : const CircularProgressIndicator(strokeWidth: 2),
                    )
                  : _Body(booking: b, state: state),
            ),
          ],
        ),
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.booking, required this.state});

  final Booking booking;
  final BookingsState state;

  @override
  Widget build(BuildContext context) {
    final b = booking;
    final e = state.equipmentOf(b);
    final now = state.now;
    final overdue = b.isOverdue(now);
    final mine = b.userId == state.userId;
    final editable =
        mine && (b.status == BookingStatus.pending || b.status == BookingStatus.confirmed) && b.end.isAfter(now);
    final sameDay = state.all
        .where(
          (o) => o.id != b.id && o.equipmentId == b.equipmentId && o.status.isOpen && Dates.sameDay(o.start, b.start),
        )
        .toList();
    return ListView(
      padding: const EdgeInsets.fromLTRB(AppSpacing.l, AppSpacing.s, AppSpacing.l, AppSpacing.xl),
      children: [
        PassCard(
          top: Row(
            children: [
              EquipmentIllustration(
                kind: e.illustration,
                background: e.background,
                photoUrl: e.cover?.thumbUrl,
                size: 56,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      e.name,
                      style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${e.category} · ${e.code}',
                      style: AppTextStyles.mono(size: 12, color: AppColors.onInkMuted).copyWith(letterSpacing: 0),
                    ),
                  ],
                ),
              ),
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
                    MonoLabel(Dates.relativeDay(b.start, now), color: AppColors.onInkMuted),
                    const SizedBox(height: 4),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        Dates.range(b.start, b.end),
                        style: AppTextStyles.title.copyWith(color: Colors.white, fontSize: 26),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      bookingCode(b),
                      style: AppTextStyles.mono(size: 13, color: AppColors.onInkMuted).copyWith(letterSpacing: 1.5),
                    ),
                  ],
                ),
              ),
              if (b.status.isOpen)
                Semantics(
                  button: true,
                  label: 'Показати QR-код',
                  child: GestureDetector(
                    onTap: () => showBookingQr(context, b, e, now),
                    child: QrCodeMark(size: 84, data: ScanCodes.booking(b.id)),
                  ),
                ),
            ],
          ),
        ),
        if (b.status == BookingStatus.issued) ...[
          const SizedBox(height: 14),
          _Banner(
            icon: overdue ? 'triangle-alert' : 'clock',
            color: overdue ? AppColors.bad : AppColors.accent,
            text: overdue
                ? 'Час повернення минув. Поверніть обладнання в ${e.room}.'
                : 'Поверніть до ${Dates.time(b.end)} · ${Dates.remaining(b.end, now)}',
          ),
        ],
        if (b.status == BookingStatus.pending) ...[
          const SizedBox(height: 14),
          const _Banner(
            icon: 'clock',
            color: AppColors.warn,
            text: 'Заявка чекає на підтвердження лаборанта. Ми надішлемо сповіщення.',
          ),
        ],
        const SizedBox(height: 18),
        _Facts(
          rows: [
            ('map-pin', 'Місце видачі', e.room),
            ('calendar', 'Дата', Dates.weekdayDayMonth(b.start)),
            ('clock', 'Тривалість', Dates.duration(b.duration)),
            ('list-checks', 'Мета', b.purpose),
            if (b.note.isNotEmpty) ('pencil', 'Коментар', b.note),
            ('bell', 'Нагадування', b.remind ? 'за 30 хв' : 'вимкнено'),
            if (b.rejectReason != null) ('circle-x', 'Причина відмови', b.rejectReason!),
            ('info', 'Створено', '${Dates.dayMonthShort(b.createdAt)}, ${Dates.time(b.createdAt)}'),
          ],
        ),
        const SizedBox(height: 22),
        MonoLabel('Зайнятість · ${Dates.relativeDay(b.start, now)}'),
        const SizedBox(height: 8),
        OccupancyBar(day: b.start, busy: sameDay, selection: (b.start, b.end)),
        const SizedBox(height: 26),
        if (b.status == BookingStatus.issued && mine)
          AppButton(
            label: 'Продовжити на 1 год',
            icon: 'calendar-clock',
            onPressed: () => context.read<BookingsBloc>().add(BookingExtendRequested(b.id)),
          ),
        if (editable) ...[
          AppButton(
            label: 'Змінити час',
            icon: 'pencil',
            variant: AppButtonVariant.ghost,
            onPressed: () => showBookingSheet(context, equipment: e, editing: b),
          ),
          const SizedBox(height: 12),
          AppButton(
            label: 'Скасувати бронювання',
            icon: 'circle-x',
            variant: AppButtonVariant.danger,
            onPressed: () => confirmCancelBooking(context, b, e),
          ),
        ],
        if (!b.status.isOpen || b.segment(now) == BookingSegment.history)
          AppButton(
            label: 'Забронювати знову',
            icon: 'rotate-ccw',
            variant: AppButtonVariant.ghost,
            onPressed: () => Navigator.of(context).pushNamed(AppRoutes.equipment, arguments: e.id),
          ),
      ],
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner({required this.icon, required this.color, required this.text});

  final String icon;
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(16)),
    child: Row(
      children: [
        AppIcon(icon, size: 20, color: color),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: TextStyle(color: color, fontSize: 15, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    ),
  );
}

class _Facts extends StatelessWidget {
  const _Facts({required this.rows});

  final List<(String, String, String)> rows;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(AppRadius.card),
      border: Border.all(color: AppColors.line),
    ),
    child: Column(
      children: [
        for (var i = 0; i < rows.length; i++) ...[
          if (i > 0) const Divider(height: 1, indent: 52, color: AppColors.line),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppIcon(rows[i].$1, size: 20, color: AppColors.ink2),
                const SizedBox(width: 16),
                Text(rows[i].$2, style: const TextStyle(fontSize: 16, color: AppColors.ink2)),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    rows[i].$3,
                    textAlign: TextAlign.right,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    ),
  );
}
