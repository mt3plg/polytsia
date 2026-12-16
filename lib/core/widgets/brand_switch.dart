import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

// перемикач як у макеті: чорна доріжка і помаранчева кулька, коли увімкнено
class BrandSwitch extends StatelessWidget {
  const BrandSwitch({super.key, required this.value, required this.onChanged, this.label});

  final bool value;
  final ValueChanged<bool>? onChanged;
  final String? label;

  @override
  Widget build(BuildContext context) => Semantics(
    toggled: value,
    label: label,
    enabled: onChanged != null,
    child: GestureDetector(
      onTap: onChanged == null ? null : () => onChanged!(!value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: 54,
        height: 32,
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: value ? AppColors.ink : AppColors.stone,
          borderRadius: BorderRadius.circular(16),
        ),
        child: AnimatedAlign(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          alignment: value ? Alignment.centerRight : Alignment.centerLeft,
          child: Container(
            width: 26,
            height: 26,
            decoration: BoxDecoration(color: value ? AppColors.accent : AppColors.surface, shape: BoxShape.circle),
          ),
        ),
      ),
    ),
  );
}

// рядок-картка з іконкою, текстом і перемикачем
class SwitchCard extends StatelessWidget {
  const SwitchCard({super.key, required this.icon, required this.label, required this.value, required this.onChanged});

  final Widget icon;
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: () => onChanged(!value),
    child: Container(
      height: 62,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.line),
      ),
      child: Row(
        children: [
          icon,
          const SizedBox(width: 14),
          Expanded(
            child: Text(label, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
          ),
          BrandSwitch(value: value, onChanged: onChanged, label: label),
        ],
      ),
    ),
  );
}
