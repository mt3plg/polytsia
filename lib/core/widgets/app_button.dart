import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import 'app_icon.dart';

enum AppButtonVariant { ink, accent, ghost, danger }

/// Основна кнопка застосунку у формі «пігулки» (висота 54, ціль натискання ≥ 44 pt).
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = AppButtonVariant.ink,
    this.icon,
    this.expand = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final AppButtonVariant variant;
  final String? icon;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final (bg, fg, border) = switch (variant) {
      AppButtonVariant.ink => (AppColors.ink, Colors.white, null),
      AppButtonVariant.accent => (AppColors.accent, Colors.white, null),
      AppButtonVariant.ghost => (AppColors.surface, AppColors.ink, AppColors.line),
      AppButtonVariant.danger => (AppColors.surface, AppColors.bad, AppColors.line),
    };
    final enabled = onPressed != null;

    final button = Material(
      color: enabled ? bg : bg.withValues(alpha: 0.35),
      shape: StadiumBorder(side: border == null ? BorderSide.none : BorderSide(color: border)),
      child: InkWell(
        onTap: onPressed,
        customBorder: const StadiumBorder(),
        child: SizedBox(
          height: 54,
          child: Row(
            mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (!expand) const SizedBox(width: 24),
              if (icon != null) ...[AppIcon(icon!, size: 20, color: fg), const SizedBox(width: 8)],
              Text(label, style: TextStyle(color: fg, fontSize: 17, fontWeight: FontWeight.w700)),
              if (!expand) const SizedBox(width: 24),
            ],
          ),
        ),
      ),
    );
    return expand ? SizedBox(width: double.infinity, child: button) : button;
  }
}
