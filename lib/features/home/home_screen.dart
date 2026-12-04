import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/data/mock_data.dart';
import '../../core/data/models.dart';
import '../../core/services/auth_repository.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/codes.dart';
import '../../core/widgets/coming_soon.dart';
import '../../core/widgets/equipment_card.dart';
import '../../core/widgets/equipment_illustration.dart';
import '../../core/widgets/labels.dart';
import '../../core/widgets/pass_card.dart';
import '../../core/widgets/polytsia_logo.dart';
import '../../core/widgets/round_icon_button.dart';

// головна: ім’я з firebase auth, решта з MockData
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.onOpenCatalog, required this.onOpenBookings});

  final VoidCallback onOpenCatalog;
  final VoidCallback onOpenBookings;

  static const _weekdays = ['понеділок', 'вівторок', 'середа', 'четвер', 'пʼятниця', 'субота', 'неділя'];
  static const _months = [
    'січня',
    'лютого',
    'березня',
    'квітня',
    'травня',
    'червня',
    'липня',
    'серпня',
    'вересня',
    'жовтня',
    'листопада',
    'грудня',
  ];

  String _today() {
    final d = DateTime.now();
    return '${_weekdays[d.weekday - 1]}, ${d.day} ${_months[d.month - 1]}';
  }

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
              RoundIconButton(
                icon: 'bell',
                showDot: true,
                tooltip: 'Сповіщення',
                onPressed: () => showComingSoon(context, 'Сповіщення'),
              ),
            ],
          ),
          const SizedBox(height: 20),
          MonoLabel(_today()),
          const SizedBox(height: 4),
          _Greeting(repo: context.read<AuthRepository>()),
          const SizedBox(height: 18),
          const _ActiveBookingCard(),
          const SizedBox(height: 28),
          _SectionTitle(title: 'Вільне зараз', action: 'Усі ${MockData.catalog.length}', onAction: onOpenCatalog),
          const SizedBox(height: 12),
          SizedBox(
            height: 248,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              clipBehavior: Clip.none,
              itemCount: MockData.availableNow.length,
              separatorBuilder: (_, _) => const SizedBox(width: 12),
              itemBuilder: (_, i) => EquipmentCard(equipment: MockData.availableNow[i]),
            ),
          ),
          const SizedBox(height: 28),
          _SectionTitle(title: 'Цього тижня', action: 'Усі', onAction: onOpenBookings),
          const SizedBox(height: 12),
          for (final b in MockData.bookings.skip(1)) ...[BookingTile(booking: b), const SizedBox(height: 10)],
        ],
      ),
    );
  }
}

class _ActiveBookingCard extends StatelessWidget {
  const _ActiveBookingCard();

  @override
  Widget build(BuildContext context) {
    const e = MockData.activeEquipment;
    return PassCard(
      top: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const MonoLabel('Активне бронювання', color: AppColors.onInkMuted),
                const SizedBox(height: 8),
                Text(e.name, style: AppTextStyles.title.copyWith(fontSize: 24, color: Colors.white)),
                const SizedBox(height: 4),
                Text('${e.category} · ${e.room}', style: const TextStyle(fontSize: 14, color: Color(0xFFB9B5AD))),
              ],
            ),
          ),
          EquipmentIllustration(kind: e.illustration, background: e.background),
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
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(MockData.activeReturnAt, style: AppTextStyles.title.copyWith(color: Colors.white)),
                    const SizedBox(width: 10),
                    const Text(
                      MockData.activeRemaining,
                      style: TextStyle(color: AppColors.accent, fontSize: 15, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const QrCodeMark(),
        ],
      ),
    );
  }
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
        GestureDetector(
          onTap: onAction,
          child: Text(
            action!,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.ink2),
          ),
        ),
    ],
  );
}

// вітання оновиться само, якщо ім’я змінили в профілі
class _Greeting extends StatelessWidget {
  const _Greeting({required this.repo});

  final AuthRepository repo;

  @override
  Widget build(BuildContext context) => StreamBuilder<AppUser?>(
    stream: repo.userChanges(),
    initialData: repo.currentUser,
    builder: (_, s) => Text('Привіт, ${s.data?.firstName ?? 'друже'}', style: AppTextStyles.title),
  );
}
