import 'package:flutter/material.dart';

import '../../app/routes.dart';
import '../../core/data/mock_data.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_icon.dart';
import '../../core/widgets/codes.dart';
import '../../core/widgets/labels.dart';
import '../../core/widgets/menu_group.dart';
import '../../core/widgets/pass_card.dart';
import '../../core/widgets/polytsia_logo.dart';
import '../../core/widgets/round_icon_button.dart';

/// Профіль користувача (ФВ-9): цифровий пропуск, статистика, налаштування.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    const user = MockData.user;
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(AppSpacing.l, AppSpacing.s, AppSpacing.l, AppSpacing.tabBarInset),
        children: [
          Row(
            children: [
              const Expanded(child: Text('Профіль', style: AppTextStyles.display)),
              RoundIconButton(icon: 'pencil', tooltip: 'Редагувати профіль', onPressed: () {}),
            ],
          ),
          const SizedBox(height: 16),
          const _MemberPass(),
          const SizedBox(height: 16),
          const _Stats(),
          const SizedBox(height: 16),
          MenuGroup(children: [
            const MenuRow(icon: 'user', label: 'Особисті дані'),
            MenuRow(
              icon: 'key-round',
              label: 'Змінити пароль',
              onTap: () => Navigator.of(context).pushNamed(AppRoutes.changePassword),
            ),
            const MenuRow(icon: 'bell', label: 'Сповіщення', badge: 2),
            MenuRow(
              icon: 'log-out',
              label: 'Вийти',
              destructive: true,
              showChevron: false,
              onTap: () => Navigator.of(context, rootNavigator: true)
                  .pushNamedAndRemoveUntil(AppRoutes.login, (_) => false),
            ),
          ]),
          if (user.isAdmin) ...[
            const SizedBox(height: 24),
            const Padding(padding: EdgeInsets.only(left: 2, bottom: 8), child: MonoLabel('Адміністрування')),
            const MenuGroup(children: [
              MenuRow(icon: 'wrench', label: 'Обладнання', value: '128'),
              MenuRow(icon: 'inbox', label: 'Заявки', badge: 5),
            ]),
          ],
        ],
      ),
    );
  }
}

class _MemberPass extends StatelessWidget {
  const _MemberPass();

  @override
  Widget build(BuildContext context) {
    const user = MockData.user;
    return PassCard(
      top: Row(
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: const BoxDecoration(color: AppColors.accent, shape: BoxShape.circle),
                alignment: Alignment.center,
                child: Text(user.initials,
                    style: const TextStyle(color: Colors.white, fontSize: 21, fontWeight: FontWeight.w800)),
              ),
              Positioned(
                right: -4,
                bottom: -4,
                child: Container(
                  width: 24,
                  height: 24,
                  decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                  child: const Center(child: AppIcon('camera', size: 13)),
                ),
              ),
            ],
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(user.fullName, style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                Text('${user.group} · ${user.role}',
                    style: AppTextStyles.mono(size: 13, color: AppColors.onInkMuted).copyWith(letterSpacing: 0)),
              ],
            ),
          ),
          const PolytsiaLogo(size: 26),
        ],
      ),
      bottom: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const MonoLabel('Ваш пропуск', color: AppColors.onInkMuted, size: 10),
                const SizedBox(height: 6),
                Text(user.passId,
                    style: AppTextStyles.mono(size: 17, color: Colors.white, weight: FontWeight.w600).copyWith(letterSpacing: 0)),
              ],
            ),
          ),
          const Barcode(width: 120, height: 38, color: Colors.white),
        ],
      ),
    );
  }
}

class _Stats extends StatelessWidget {
  const _Stats();

  @override
  Widget build(BuildContext context) {
    const user = MockData.user;
    final items = [
      (user.activeCount, 'Активне', AppColors.accent),
      (user.completedCount, 'Завершено', AppColors.ink),
      (user.overdueCount, 'Прострочено', AppColors.ink),
    ];
    return Container(
      height: 80,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.line),
      ),
      child: Row(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) Container(width: 1, height: 48, color: AppColors.line),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${items[i].$1}', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: items[i].$3)),
                    MonoLabel(items[i].$2, size: 10),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
