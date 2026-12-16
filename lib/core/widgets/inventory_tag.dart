import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'codes.dart';

// інвентарна бірка: ІНВ | ФТ-0142 |||||
class InventoryTag extends StatelessWidget {
  const InventoryTag(this.code, {super.key});

  final String code;

  @override
  Widget build(BuildContext context) => Container(
    height: 34,
    padding: const EdgeInsets.symmetric(horizontal: 10),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(8),
      border: Border.all(color: AppColors.ink2, width: 1.3),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'ІНВ',
          style: AppTextStyles.mono(size: 12, color: AppColors.ink, weight: FontWeight.w700),
        ),
        Container(width: 1.3, height: 18, margin: const EdgeInsets.symmetric(horizontal: 8), color: AppColors.ink),
        Text(code, style: AppTextStyles.mono(size: 13, color: AppColors.ink).copyWith(letterSpacing: 0.4)),
        const SizedBox(width: 10),
        Barcode(width: 32, height: 16, color: AppColors.ink, seed: code.hashCode.abs() % 9),
      ],
    ),
  );
}
