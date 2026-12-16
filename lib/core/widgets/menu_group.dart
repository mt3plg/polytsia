import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';
import 'app_icon.dart';

// група пунктів меню, як у налаштуваннях ios
class MenuGroup extends StatelessWidget {
  const MenuGroup({super.key, required this.children});

  final List<MenuRow> children;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(AppRadius.card),
      border: Border.all(color: AppColors.line),
    ),
    clipBehavior: Clip.antiAlias,
    child: Column(
      children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0) const Divider(height: 1, thickness: 1, indent: 52, color: AppColors.line),
          children[i],
        ],
      ],
    ),
  );
}

// пункт меню: іконка, текст, значення/бейдж, стрілка
class MenuRow extends StatelessWidget {
  const MenuRow({
    super.key,
    required this.icon,
    required this.label,
    this.onTap,
    this.value,
    this.badge,
    this.destructive = false,
    this.showChevron = true,
    this.loading = false,
  });

  final String icon;
  final String label;
  final VoidCallback? onTap;
  final String? value;
  final int? badge;
  final bool destructive;
  final bool showChevron;

  // крутилка замість бейджа, поки йде запит
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final color = destructive ? AppColors.bad : AppColors.ink;
    return InkWell(
      onTap: onTap,
      child: SizedBox(
        height: 52,
        child: Row(
          children: [
            const SizedBox(width: 16),
            AppIcon(icon, size: 22, color: color),
            const SizedBox(width: 14),
            Expanded(
              child: Text(label, style: AppTextStyles.body.copyWith(color: color)),
            ),
            if (value != null)
              Text(value!, style: AppTextStyles.mono(size: 15, color: AppColors.ink2).copyWith(letterSpacing: 0)),
            if (loading)
              const CupertinoActivityIndicator(radius: 9)
            else if (badge != null)
              Container(
                constraints: const BoxConstraints(minWidth: 24),
                height: 22,
                padding: const EdgeInsets.symmetric(horizontal: 7),
                alignment: Alignment.center,
                decoration: BoxDecoration(color: AppColors.accent, borderRadius: BorderRadius.circular(11)),
                child: Text(
                  '$badge',
                  style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700),
                ),
              ),
            if (showChevron) ...[
              const SizedBox(width: 8),
              const AppIcon('chevron-right', size: 16, color: AppColors.ink3),
            ],
            const SizedBox(width: 14),
          ],
        ),
      ),
    );
  }
}
