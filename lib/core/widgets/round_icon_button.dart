import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import 'app_icon.dart';

/// Кругла кнопка 44×44 у верхній панелі («назад», «сповіщення», «редагувати»).
class RoundIconButton extends StatelessWidget {
  const RoundIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    this.filled = false,
    this.showDot = false,
    this.tooltip,
  });

  final String icon;
  final VoidCallback? onPressed;
  final bool filled;

  /// Помаранчева крапка — є непрочитане.
  final bool showDot;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final button = Material(
      color: filled ? AppColors.ink : AppColors.surface,
      shape: CircleBorder(side: filled ? BorderSide.none : const BorderSide(color: AppColors.line)),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onPressed,
        child: SizedBox.square(
          dimension: 44,
          child: Center(child: AppIcon(icon, size: 20, color: filled ? Colors.white : AppColors.ink)),
        ),
      ),
    );
    return Tooltip(
      message: tooltip ?? '',
      triggerMode: tooltip == null ? TooltipTriggerMode.manual : TooltipTriggerMode.longPress,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          button,
          if (showDot)
            Positioned(
              top: 0,
              right: 0,
              child: Container(
                width: 11,
                height: 11,
                decoration: BoxDecoration(
                  color: AppColors.accent,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.paper, width: 2),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Кнопка «назад» для екранів, відкритих через Navigator.push.
class BackRoundButton extends StatelessWidget {
  const BackRoundButton({super.key});

  @override
  Widget build(BuildContext context) =>
      RoundIconButton(icon: 'chevron-left', tooltip: 'Назад', onPressed: () => Navigator.of(context).maybePop());
}
