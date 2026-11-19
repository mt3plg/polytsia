import 'package:flutter/material.dart';

import '../data/models.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';
import 'equipment_illustration.dart';
import 'labels.dart';

/// Картка обладнання для списків і сіток: ілюстрація, категорія, назва, доступність.
class EquipmentCard extends StatelessWidget {
  const EquipmentCard({super.key, required this.equipment, this.width = 152, this.onTap, this.showAvailability = true});

  final Equipment equipment;
  final double width;
  final VoidCallback? onTap;
  final bool showAvailability;

  @override
  Widget build(BuildContext context) {
    final e = equipment;
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.card),
        side: const BorderSide(color: AppColors.line),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.card),
        child: SizedBox(
          width: width,
          child: Padding(
            padding: const EdgeInsets.all(6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                EquipmentIllustration(kind: e.illustration, background: e.background, size: width - 12, radius: 16),
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 12, 8, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      MonoLabel(e.category, size: 10),
                      const SizedBox(height: 4),
                      Text(e.name, maxLines: 1, overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                      if (showAvailability) ...[
                        const SizedBox(height: 6),
                        StatusDot(e.availability, color: e.availabilityColor ?? AppColors.ok),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Рядок бронювання у списку «Цього тижня»: дата, назва, час, штамп статусу.
class BookingTile extends StatelessWidget {
  const BookingTile({super.key, required this.booking});

  final Booking booking;

  @override
  Widget build(BuildContext context) {
    final b = booking;
    return Container(
      height: 68,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.line),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 60,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(b.weekday.toUpperCase(), style: AppTextStyles.mono(size: 11, weight: FontWeight.w600)),
                Text(b.day, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
              ],
            ),
          ),
          Container(width: 1, height: 44, color: AppColors.line),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(b.equipment.name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                const SizedBox(height: 2),
                Text('${b.time} · ${b.equipment.room}',
                    style: AppTextStyles.mono(size: 12, color: AppColors.ink2).copyWith(letterSpacing: 0)),
              ],
            ),
          ),
          StatusStamp(b.status, color: b.statusColor),
          const SizedBox(width: 14),
        ],
      ),
    );
  }
}
