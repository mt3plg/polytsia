import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Моноширинний шрифт для інвентарних номерів, часу та службових підписів.
const String kMonoFont = 'Menlo';

abstract final class AppTextStyles {
  static const display = TextStyle(fontSize: 34, fontWeight: FontWeight.w800, letterSpacing: -0.9, height: 1.1, color: AppColors.ink);
  static const title = TextStyle(fontSize: 30, fontWeight: FontWeight.w800, letterSpacing: -0.8, color: AppColors.ink);
  static const section = TextStyle(fontSize: 20, fontWeight: FontWeight.w800, letterSpacing: -0.4, color: AppColors.ink);
  static const cardTitle = TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: AppColors.ink);
  static const body = TextStyle(fontSize: 17, fontWeight: FontWeight.w500, color: AppColors.ink);
  static const secondary = TextStyle(fontSize: 15, height: 1.4, color: AppColors.ink2);
  static const small = TextStyle(fontSize: 13, color: AppColors.ink2);

  /// Моно-підпис у верхньому регістрі («ПОШТА», «ПОВЕРНУТИ ДО»).
  static TextStyle mono({double size = 11, Color color = AppColors.ink2, FontWeight weight = FontWeight.w500}) =>
      TextStyle(fontFamily: kMonoFont, fontSize: size, color: color, fontWeight: weight, letterSpacing: 0.6);
}

abstract final class AppTheme {
  static ThemeData light() {
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.accent,
      primary: AppColors.ink,
      onPrimary: Colors.white,
      secondary: AppColors.accent,
      surface: AppColors.surface,
      error: AppColors.bad,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: AppColors.paper,
      splashFactory: NoSplash.splashFactory,
      textSelectionTheme: const TextSelectionThemeData(cursorColor: AppColors.accent),
      dividerColor: AppColors.line,
    );
  }
}
