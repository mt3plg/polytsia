import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

// вкладки з підкресленням і лічильником: «Активні ③  Майбутні  Історія»
class SegmentTabs extends StatelessWidget {
  const SegmentTabs({
    super.key,
    required this.labels,
    required this.index,
    required this.onChanged,
    this.badges = const {},
  });

  final List<String> labels;
  final int index;
  final ValueChanged<int> onChanged;

  // номер вкладки → число в помаранчевому кружечку
  final Map<int, int> badges;

  @override
  Widget build(BuildContext context) => Container(
    decoration: const BoxDecoration(
      border: Border(bottom: BorderSide(color: AppColors.line)),
    ),
    child: Row(
      children: [
        for (var i = 0; i < labels.length; i++) ...[
          if (i > 0) const SizedBox(width: 26),
          Semantics(
            selected: i == index,
            button: true,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => onChanged(i),
              child: Container(
                padding: const EdgeInsets.only(top: 8, bottom: 10),
                decoration: BoxDecoration(
                  border: Border(bottom: BorderSide(color: i == index ? AppColors.ink : Colors.transparent, width: 3)),
                ),
                child: Row(
                  children: [
                    Text(
                      labels[i],
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: i == index ? FontWeight.w800 : FontWeight.w600,
                        color: i == index ? AppColors.ink : AppColors.ink2,
                      ),
                    ),
                    if ((badges[i] ?? 0) > 0) ...[
                      const SizedBox(width: 6),
                      Container(
                        constraints: const BoxConstraints(minWidth: 22),
                        height: 22,
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(color: AppColors.accent, borderRadius: BorderRadius.circular(11)),
                        child: Text(
                          '${badges[i]}',
                          style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ],
    ),
  );
}
