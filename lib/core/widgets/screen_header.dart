import 'package:flutter/material.dart';

import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';
import 'labels.dart';
import 'round_icon_button.dart';

/// Компактна шапка вкладеного екрана: кругла кнопка «назад» і заголовок по центру.
class CompactHeader extends StatelessWidget {
  const CompactHeader({super.key, this.title = '', this.trailing});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(AppSpacing.l, AppSpacing.s, AppSpacing.l, AppSpacing.s),
        child: SizedBox(
          height: 44,
          child: Stack(
            alignment: Alignment.center,
            children: [
              const Align(alignment: Alignment.centerLeft, child: BackRoundButton()),
              Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
              if (trailing != null) Align(alignment: Alignment.centerRight, child: trailing),
            ],
          ),
        ),
      );
}

/// Велика шапка кореневого екрана вкладки: моно-надрядок і заголовок 34 pt.
class LargeHeader extends StatelessWidget {
  const LargeHeader({super.key, required this.title, this.overline, this.trailing});

  final String title;
  final String? overline;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (trailing != null) Align(alignment: Alignment.centerRight, child: trailing) else const SizedBox(height: 44),
          const SizedBox(height: 4),
          if (overline != null) ...[MonoLabel(overline!), const SizedBox(height: 4)],
          Text(title, style: AppTextStyles.display),
        ],
      );
}
