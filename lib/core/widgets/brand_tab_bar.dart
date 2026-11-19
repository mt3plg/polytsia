import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import 'app_icon.dart';

class BrandTab {
  const BrandTab(this.label, this.icon);

  final String label;
  final String icon;
}

/// Плаваюча панель вкладок у темному кольорі бренду (за поведінкою — стандартна панель iOS).
class BrandTabBar extends StatelessWidget {
  const BrandTabBar({super.key, required this.tabs, required this.currentIndex, required this.onTap});

  final List<BrandTab> tabs;
  final int currentIndex;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.only(bottom: 8),
      child: Container(
        height: 62,
        margin: const EdgeInsets.symmetric(horizontal: 21),
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: AppColors.ink,
          borderRadius: BorderRadius.circular(31),
          boxShadow: const [BoxShadow(color: Color(0x2E000000), blurRadius: 20, offset: Offset(0, 6))],
        ),
        child: Row(
          children: [
            for (var i = 0; i < tabs.length; i++)
              Expanded(child: _TabItem(tab: tabs[i], selected: i == currentIndex, onTap: () => onTap(i))),
          ],
        ),
      ),
    );
  }
}

class _TabItem extends StatelessWidget {
  const _TabItem({required this.tab, required this.selected, required this.onTap});

  final BrandTab tab;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? Colors.white : const Color(0xFF8D8A84);
    return Semantics(
      selected: selected,
      button: true,
      label: tab.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          decoration: BoxDecoration(
            color: selected ? Colors.white.withValues(alpha: 0.12) : Colors.transparent,
            borderRadius: BorderRadius.circular(27),
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  AppIcon(tab.icon, size: 22, color: color),
                  const SizedBox(height: 3),
                  Text(tab.label, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: color)),
                ],
              ),
              if (selected)
                Positioned(
                  top: 8,
                  right: 22,
                  child: Container(
                    width: 7,
                    height: 7,
                    decoration: const BoxDecoration(color: AppColors.accent, shape: BoxShape.circle),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
