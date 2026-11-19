import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// Службовий моно-підпис у верхньому регістрі: «ПОВЕРНУТИ ДО», «АДМІНІСТРУВАННЯ».
class MonoLabel extends StatelessWidget {
  const MonoLabel(this.text, {super.key, this.color = AppColors.ink2, this.size = 11});

  final String text;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => Text(text.toUpperCase(), style: AppTextStyles.mono(size: size, color: color));
}

/// Статус-«штамп» у рамці: ВИДАНО, ПІДТВЕРДЖЕНО, ОЧІКУЄ.
class StatusStamp extends StatelessWidget {
  const StatusStamp(this.label, {super.key, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          border: Border.all(color: color, width: 1.2),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(
          label.toUpperCase(),
          style: AppTextStyles.mono(size: 10.5, color: color, weight: FontWeight.w600).copyWith(letterSpacing: 0.8),
        ),
      );
}

/// Кольорова крапка зі статусом доступності: «● Вільно».
class StatusDot extends StatelessWidget {
  const StatusDot(this.label, {super.key, required this.color, this.size = 12});

  final String label;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
          const SizedBox(width: 5),
          Text(label, style: TextStyle(fontSize: size, fontWeight: FontWeight.w600, color: color)),
        ],
      );
}

/// Вибірний чип-«пігулка» (ролі, категорії, мета бронювання).
class ChoicePill extends StatelessWidget {
  const ChoicePill({super.key, required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        selected: selected,
        button: true,
        child: GestureDetector(
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            height: 40,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: selected ? AppColors.ink : AppColors.surface,
              borderRadius: BorderRadius.circular(20),
              border: selected ? null : Border.all(color: AppColors.line),
            ),
            // widthFactor: 1 — чип за шириною тексту, а не на всю доступну ширину.
            child: Align(
              widthFactor: 1,
              child: Text(
                label,
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: selected ? Colors.white : AppColors.ink),
              ),
            ),
          ),
        ),
      );
}

/// Індикатор надійності пароля з чотирьох сегментів.
class StrengthBar extends StatelessWidget {
  const StrengthBar({super.key, required this.level, this.max = 4});

  final int level;
  final int max;

  @override
  Widget build(BuildContext context) {
    final color = switch (level) { <= 1 => AppColors.bad, 2 => AppColors.warn, _ => AppColors.ok };
    return Row(
      children: [
        for (var i = 0; i < max; i++) ...[
          if (i > 0) const SizedBox(width: 6),
          Expanded(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              height: 5,
              decoration: BoxDecoration(
                color: i < level ? color : AppColors.stone,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
