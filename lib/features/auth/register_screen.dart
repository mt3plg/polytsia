import 'package:flutter/material.dart';

import '../../app/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_icon.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/labels.dart';
import '../../core/widgets/screen_header.dart';
import 'password_rules.dart';

/// Екран реєстрації (ФВ-1, ФВ-14). Стан інтерфейсу: роль, згода, надійність пароля.
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  static const _roles = ['Студент', 'Викладач', 'Лаборант'];
  int _role = 0;
  bool _agreed = true;
  String _password = '';

  @override
  Widget build(BuildContext context) {
    final strength = PasswordRules.strength(_password);
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const CompactHeader(title: 'Реєстрація'),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(AppSpacing.l, AppSpacing.s, AppSpacing.l, AppSpacing.xl),
                children: [
                  const _PhotoPicker(),
                  const SizedBox(height: 24),
                  const MonoLabel('Я —'),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (var i = 0; i < _roles.length; i++)
                        ChoicePill(label: _roles[i], selected: _role == i, onTap: () => setState(() => _role = i)),
                    ],
                  ),
                  const SizedBox(height: 20),
                  const AppTextField(label: 'Ім’я та прізвище', hint: 'Олександр Коваленко', textInputAction: TextInputAction.next),
                  const SizedBox(height: 14),
                  const AppTextField(label: 'Пошта', hint: 'name@lpnu.ua', keyboardType: TextInputType.emailAddress),
                  const SizedBox(height: 14),
                  const AppTextField(label: 'Телефон', hint: '+380', keyboardType: TextInputType.phone),
                  const SizedBox(height: 14),
                  AppTextField(
                    label: 'Пароль',
                    hint: 'Мінімум 8 символів',
                    isPassword: true,
                    onChanged: (v) => setState(() => _password = v),
                  ),
                  const SizedBox(height: 10),
                  StrengthBar(level: strength),
                  const SizedBox(height: 6),
                  Text(
                    _password.isEmpty ? 'Надійність пароля з’явиться під час введення' : PasswordRules.label(strength),
                    style: AppTextStyles.small,
                  ),
                  const SizedBox(height: 18),
                  _Agreement(value: _agreed, onChanged: (v) => setState(() => _agreed = v)),
                  const SizedBox(height: 24),
                  AppButton(
                    label: 'Створити акаунт',
                    onPressed: _agreed
                        ? () => Navigator.of(context).pushNamedAndRemoveUntil(AppRoutes.home, (_) => false)
                        : null,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PhotoPicker extends StatelessWidget {
  const _PhotoPicker();

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.ink, width: 1.5),
                ),
                child: const Center(child: AppIcon('camera', size: 26)),
              ),
              Positioned(
                right: -2,
                bottom: -2,
                child: Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: AppColors.accent,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.paper, width: 2),
                  ),
                  child: const Center(child: AppIcon('plus', size: 16, color: Colors.white)),
                ),
              ),
            ],
          ),
          const SizedBox(width: 18),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Фото профілю', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                SizedBox(height: 4),
                Text('Допоможе лаборанту впізнати вас під час видачі', style: AppTextStyles.small),
              ],
            ),
          ),
        ],
      );
}

class _Agreement extends StatelessWidget {
  const _Agreement({required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onChanged(!value),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                color: value ? AppColors.ink : AppColors.surface,
                borderRadius: BorderRadius.circular(7),
                border: value ? null : Border.all(color: AppColors.ink3, width: 1.5),
              ),
              child: value ? const Center(child: AppIcon('check', size: 16, color: Colors.white)) : null,
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Text('Погоджуюся з правилами користування спільним обладнанням',
                  style: TextStyle(fontSize: 14, height: 1.35)),
            ),
          ],
        ),
      );
}
