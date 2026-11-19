import 'package:flutter/material.dart';

import '../../app/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/equipment_illustration.dart';
import '../../core/widgets/polytsia_logo.dart';

/// Екран входу (ФВ-2). Без бізнес-логіки: «Увійти» одразу відкриває головну.
class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});

  void _signIn(BuildContext context) =>
      Navigator.of(context).pushNamedAndRemoveUntil(AppRoutes.home, (_) => false);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(AppSpacing.l, AppSpacing.l, AppSpacing.l, AppSpacing.xl),
          children: [
            const Align(alignment: Alignment.centerLeft, child: PolytsiaLogo(showWordmark: true)),
            const SizedBox(height: 40),
            const Text('Спільне обладнання', style: AppTextStyles.display),
            Text('кафедри — онлайн', style: AppTextStyles.display.copyWith(color: AppColors.accent)),
            const SizedBox(height: 12),
            const Text(
              'Бронюйте камери, проєктори та лабораторну техніку й отримуйте їх за QR-кодом.',
              style: AppTextStyles.secondary,
            ),
            const SizedBox(height: 24),
            const _Shelf(),
            const SizedBox(height: 28),
            const AppTextField(
              label: 'Пошта',
              hint: 'name@lpnu.ua',
              icon: 'mail',
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
            ),
            const SizedBox(height: 14),
            const AppTextField(label: 'Пароль', hint: '••••••••', icon: 'lock', isPassword: true),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () => Navigator.of(context).pushNamed(AppRoutes.forgotPassword),
                style: TextButton.styleFrom(foregroundColor: AppColors.ink),
                child: const Text('Забули пароль?', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
              ),
            ),
            const SizedBox(height: 4),
            AppButton(label: 'Увійти', onPressed: () => _signIn(context)),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text('Немає акаунта?', style: AppTextStyles.secondary),
                TextButton(
                  onPressed: () => Navigator.of(context).pushNamed(AppRoutes.register),
                  style: TextButton.styleFrom(foregroundColor: AppColors.accent),
                  child: const Text('Зареєструватися', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// «Полиця» з трьома предметами — фірмовий мотив екрана входу.
class _Shelf extends StatelessWidget {
  const _Shelf();

  @override
  Widget build(BuildContext context) {
    const items = [('camera', AppColors.sky), ('mic', AppColors.blush), ('laptop', AppColors.lilac)];
    return LayoutBuilder(
      builder: (context, c) {
        final size = (c.maxWidth - 16) / 3;
        return Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (final (kind, bg) in items) EquipmentIllustration(kind: kind, background: bg, size: size, radius: 20),
              ],
            ),
            const SizedBox(height: 8),
            Container(height: 5, decoration: BoxDecoration(color: AppColors.ink, borderRadius: BorderRadius.circular(3))),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: List.generate(2, (_) => Container(width: 6, height: 14, color: AppColors.ink)),
              ),
            ),
          ],
        );
      },
    );
  }
}
