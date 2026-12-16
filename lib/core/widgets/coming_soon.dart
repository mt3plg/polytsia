import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

// для кнопок, чиї розділи ще не зроблені: кажемо про це, а не мовчимо
void showComingSoon(BuildContext context, String what) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text('$what — розділ у розробці'),
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.ink,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        duration: const Duration(seconds: 2),
      ),
    );
}
