import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Знак «Полиці»: полиця (біла смуга), предмет на ній і помаранчева «кулька».
class PolytsiaLogo extends StatelessWidget {
  const PolytsiaLogo({super.key, this.size = 44, this.showWordmark = false});

  final double size;
  final bool showWordmark;

  @override
  Widget build(BuildContext context) {
    final k = size / 44;
    final mark = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: AppColors.ink, borderRadius: BorderRadius.circular(size * 0.28)),
      child: Stack(
        children: [
          Positioned(left: 9 * k, top: 27 * k, child: _bar(26 * k, 3.5 * k)),
          Positioned(left: 9 * k, top: 15 * k, child: _bar(9 * k, 12 * k)),
          Positioned(
            left: 22 * k,
            top: 15 * k,
            child: Container(
              width: 12 * k,
              height: 12 * k,
              decoration: const BoxDecoration(color: AppColors.accent, shape: BoxShape.circle),
            ),
          ),
        ],
      ),
    );
    if (!showWordmark) return Semantics(label: 'Полиця', child: mark);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        mark,
        SizedBox(width: 12 * k),
        Text('Полиця', style: TextStyle(fontSize: 24 * k, fontWeight: FontWeight.w800, letterSpacing: -0.6)),
      ],
    );
  }

  Widget _bar(double w, double h) => Container(
        width: w,
        height: h,
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(2)),
      );
}
