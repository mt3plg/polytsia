import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

/// Картка-«пропуск»: верхня й нижня частини, розділені перфорацією з вирізами по краях.
/// Використовується для активного бронювання та цифрового пропуска в профілі.
class PassCard extends StatelessWidget {
  const PassCard({
    super.key,
    required this.top,
    required this.bottom,
    this.dark = true,
    this.cutoutColor = AppColors.paper,
  });

  final Widget top;
  final Widget bottom;
  final bool dark;

  /// Колір фону під карткою — ним «прорізаються» напівкруглі вирізи.
  final Color cutoutColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: dark ? AppColors.ink : AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.pass),
        border: dark ? null : Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(padding: const EdgeInsets.fromLTRB(20, 20, 20, 16), child: top),
          _Perforation(dark: dark, cutoutColor: cutoutColor),
          Padding(padding: const EdgeInsets.fromLTRB(20, 14, 20, 18), child: bottom),
        ],
      ),
    );
  }
}

class _Perforation extends StatelessWidget {
  const _Perforation({required this.dark, required this.cutoutColor});

  final bool dark;
  final Color cutoutColor;

  @override
  Widget build(BuildContext context) {
    Widget notch() => Container(
          width: 20,
          height: 20,
          decoration: BoxDecoration(
            color: cutoutColor,
            shape: BoxShape.circle,
            border: dark ? null : Border.all(color: AppColors.line),
          ),
        );
    return SizedBox(
      height: 20,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            left: 18,
            right: 18,
            child: CustomPaint(painter: DashedLinePainter(color: dark ? Colors.white54 : AppColors.line)),
          ),
          Positioned(left: -10, top: 0, child: notch()),
          Positioned(right: -10, top: 0, child: notch()),
        ],
      ),
    );
  }
}

/// Горизонтальна пунктирна лінія по центру області малювання.
class DashedLinePainter extends CustomPainter {
  const DashedLinePainter({required this.color, this.dash = 2, this.gap = 5});

  final Color color;
  final double dash;
  final double gap;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;
    final y = size.height / 2;
    for (double x = 0; x < size.width; x += dash + gap) {
      canvas.drawLine(Offset(x, y), Offset(x + dash, y), paint);
    }
  }

  @override
  bool shouldRepaint(DashedLinePainter old) => old.color != color;
}
