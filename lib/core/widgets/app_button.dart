import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import 'app_icon.dart';

enum AppButtonVariant { ink, accent, ghost, danger }

// основна кнопка-пігулка
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = AppButtonVariant.ink,
    this.icon,
    this.expand = true,
    this.loading = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final AppButtonVariant variant;
  final String? icon;
  final bool expand;

  // поки йде запит: крутилка і кнопка не натискається (без подвійної відправки)
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final (bg, fg, border) = switch (variant) {
      AppButtonVariant.ink => (AppColors.ink, Colors.white, null),
      AppButtonVariant.accent => (AppColors.accent, Colors.white, null),
      AppButtonVariant.ghost => (AppColors.surface, AppColors.ink, AppColors.line),
      AppButtonVariant.danger => (AppColors.surface, AppColors.bad, AppColors.line),
    };
    final enabled = onPressed != null && !loading;

    final button = Material(
      color: enabled || loading ? bg : bg.withValues(alpha: 0.35),
      shape: StadiumBorder(side: border == null ? BorderSide.none : BorderSide(color: border)),
      child: InkWell(
        onTap: enabled ? onPressed : null,
        customBorder: const StadiumBorder(),
        child: SizedBox(
          height: 54,
          child: Row(
            mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (loading) ...[
                SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2.2, color: fg)),
                const SizedBox(width: 10),
              ],
              if (!expand) const SizedBox(width: 24),
              if (icon != null && !loading) ...[AppIcon(icon!, size: 20, color: fg), const SizedBox(width: 8)],
              // довгий підпис (дата й час у кнопці бронювання) обрізається, а не ламає рядок
              Flexible(
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: expand ? 16 : 0),
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: fg, fontSize: 17, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              if (!expand) const SizedBox(width: 24),
            ],
          ),
        ),
      ),
    );
    return expand ? SizedBox(width: double.infinity, child: button) : button;
  }
}
