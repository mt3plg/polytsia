import 'package:flutter/material.dart';

import '../../core/data/mock_data.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/equipment_illustration.dart';
import '../../core/widgets/labels.dart';
import '../../core/widgets/pass_card.dart';
import '../../core/widgets/round_icon_button.dart';
import '../../core/widgets/screen_header.dart';

// мої бронювання, поки статика
class BookingsScreen extends StatelessWidget {
  const BookingsScreen({super.key, required this.onNewBooking});

  // нове бронювання починається з вибору речі в каталозі
  final VoidCallback onNewBooking;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(AppSpacing.l, AppSpacing.s, AppSpacing.l, AppSpacing.tabBarInset),
        children: [
          LargeHeader(
            title: 'Бронювання',
            overline: '1 активне · 2 заплановані',
            trailing: RoundIconButton(icon: 'calendar-plus', tooltip: 'Нове бронювання', onPressed: onNewBooking),
          ),
          const SizedBox(height: 18),
          for (var i = 0; i < MockData.bookings.length; i++) ...[_BookingPass(index: i), const SizedBox(height: 12)],
        ],
      ),
    );
  }
}

class _BookingPass extends StatelessWidget {
  const _BookingPass({required this.index});

  final int index;

  @override
  Widget build(BuildContext context) {
    final b = MockData.bookings[index];
    final dark = index == 0;
    final fg = dark ? Colors.white : AppColors.ink;
    final sub = dark ? AppColors.onInkMuted : AppColors.ink2;
    return PassCard(
      dark: dark,
      top: Row(
        children: [
          EquipmentIllustration(kind: b.equipment.illustration, background: b.equipment.background, size: 52),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  b.equipment.name,
                  style: TextStyle(color: fg, fontSize: 18, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 2),
                Text(
                  '${b.equipment.category} · ${b.equipment.code}',
                  style: AppTextStyles.mono(size: 12, color: sub).copyWith(letterSpacing: 0),
                ),
              ],
            ),
          ),
          StatusStamp(b.status, color: b.statusColor),
        ],
      ),
      bottom: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          MonoLabel(dark ? b.weekday : '${b.weekday}, ${b.day} листопада', color: sub),
          const SizedBox(height: 4),
          Text(
            b.time,
            style: TextStyle(color: fg, fontSize: 20, fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }
}
