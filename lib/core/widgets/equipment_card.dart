import 'package:material_ui/material_ui.dart';

import '../data/models/models.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';
import '../utils/dates.dart';
import 'app_icon.dart';
import 'equipment_illustration.dart';
import 'labels.dart';
import 'status_style.dart';

// картка обладнання для списків і сітки
class EquipmentCard extends StatelessWidget {
  const EquipmentCard({
    super.key,
    required this.equipment,
    required this.availability,
    required this.now,
    this.width = 152,
    this.onTap,
    this.favorite = false,
  });

  final Equipment equipment;
  final Availability availability;
  final DateTime now;
  final double width;
  final VoidCallback? onTap;
  final bool favorite;

  @override
  Widget build(BuildContext context) {
    final e = equipment;
    final status = availabilityLabel(availability, now);
    return Semantics(
      button: onTap != null,
      label: '${e.name}, ${e.category}, ${status.label}',
      excludeSemantics: true,
      child: Material(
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
                  Stack(
                    children: [
                      EquipmentIllustration(
                        kind: e.illustration,
                        background: e.background,
                        photoUrl: e.cover?.thumbUrl,
                        size: width - 12,
                        radius: 16,
                      ),
                      if (favorite)
                        const Positioned(top: 8, right: 8, child: AppIcon('heart', size: 18, color: AppColors.accent)),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(8, 12, 8, 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        MonoLabel(e.category, size: 10),
                        const SizedBox(height: 4),
                        Text(
                          e.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 6),
                        StatusDot(status.label, color: status.color),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// рядок бронювання: день, назва, час, статус
class BookingTile extends StatelessWidget {
  const BookingTile({super.key, required this.booking, required this.equipment, required this.now, this.onTap});

  final Booking booking;
  final Equipment equipment;
  final DateTime now;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final b = booking;
    final today = Dates.sameDay(b.start, now);
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: AppColors.line),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: SizedBox(
          height: 68,
          child: Row(
            children: [
              SizedBox(
                width: 60,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      (today ? 'сьог.' : Dates.weekdaysShort[b.start.weekday - 1]).toUpperCase(),
                      style: AppTextStyles.mono(size: 11, weight: FontWeight.w600),
                    ),
                    Text('${b.start.day}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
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
                    Text(
                      equipment.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${Dates.time(b.start)} → ${Dates.time(b.end)} · ${equipment.room}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.mono(size: 12, color: AppColors.ink2).copyWith(letterSpacing: 0),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              StatusStamp(b.status.label, color: bookingStatusColor(b.status)),
              const SizedBox(width: 14),
            ],
          ),
        ),
      ),
    );
  }
}
