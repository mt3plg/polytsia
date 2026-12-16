import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/data/models/models.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/scan_codes.dart';
import '../../core/utils/dates.dart';
import '../../core/widgets/codes.dart';
import '../../core/widgets/equipment_illustration.dart';
import '../../core/widgets/notice.dart';
import 'bloc/bookings_bloc.dart';

// спільні дії з бронюванням для списку і для деталей

// скасування через системний аркуш дій, як у макеті
Future<void> confirmCancelBooking(BuildContext context, Booking b, Equipment e) async {
  final ok = await confirmDestructive(
    context,
    title: 'Скасувати бронювання?',
    message:
        '${e.name} · ${Dates.weekdayDayMonth(b.start)}, ${Dates.time(b.start)}–${Dates.time(b.end)}.\n'
        '${e.category} стане доступним іншим.',
    confirm: 'Скасувати бронювання',
    leading: EquipmentIllustration(
      kind: e.illustration,
      background: e.background,
      photoUrl: e.cover?.thumbUrl,
      size: 56,
      radius: 14,
    ),
  );
  if (ok && context.mounted) context.read<BookingsBloc>().add(BookingCancelRequested(b.id));
}

// великий qr для видачі
Future<void> showBookingQr(BuildContext context, Booking b, Equipment e, DateTime now) => showModalBottomSheet<void>(
  context: context,
  backgroundColor: AppColors.ink,
  showDragHandle: true,
  isScrollControlled: true,
  shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
  builder: (_) => SafeArea(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            e.name,
            style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          Text(
            '${Dates.relativeDay(b.start, now)} · ${Dates.range(b.start, b.end)}',
            style: AppTextStyles.mono(size: 13, color: AppColors.onInkMuted),
          ),
          const SizedBox(height: 20),
          Semantics(
            label: 'QR-код бронювання',
            child: QrCodeMark(size: 220, data: ScanCodes.booking(b.id)),
          ),
          const SizedBox(height: 14),
          Text(
            bookingCode(b),
            style: AppTextStyles.mono(
              size: 18,
              color: Colors.white,
              weight: FontWeight.w700,
            ).copyWith(letterSpacing: 2),
          ),
          const SizedBox(height: 8),
          const Text(
            'Покажіть код лаборанту під час видачі',
            style: TextStyle(color: AppColors.onInkMuted, fontSize: 15),
          ),
        ],
      ),
    ),
  ),
);

// короткий код бронювання для звірки вручну
String bookingCode(Booking b) => ScanCodes.bookingShort(b.id);
