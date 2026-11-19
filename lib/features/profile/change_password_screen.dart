import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_icon.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/labels.dart';
import '../../core/widgets/screen_header.dart';
import '../auth/password_rules.dart';

/// Зміна пароля (ФВ-10). Вимоги до пароля перевіряються в інтерфейсі в реальному часі;
/// збереження без звернення до сервера — показує підтвердження і повертає назад.
class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _current = TextEditingController();
  final _new = TextEditingController();
  final _repeat = TextEditingController();

  @override
  void initState() {
    super.initState();
    for (final c in [_current, _new, _repeat]) {
      c.addListener(() => setState(() {}));
    }
  }

  @override
  void dispose() {
    for (final c in [_current, _new, _repeat]) {
      c.dispose();
    }
    super.dispose();
  }

  List<(String, bool)> get _rules {
    final p = _new.text;
    return [
      ('Щонайменше 8 символів', PasswordRules.longEnough(p)),
      ('Великі та малі літери', PasswordRules.mixedCase(p)),
      ('Цифра або спецсимвол', PasswordRules.digitOrSymbol(p)),
      ('Паролі збігаються', p.isNotEmpty && p == _repeat.text),
    ];
  }

  bool get _canSave => _current.text.isNotEmpty && _rules.every((r) => r.$2);

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    await showCupertinoDialog<void>(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: const Text('Пароль змінено'),
        content: const Text('Використовуйте новий пароль під час наступного входу.'),
        actions: [CupertinoDialogAction(isDefaultAction: true, onPressed: () => Navigator.pop(ctx), child: const Text('Добре'))],
      ),
    );
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final strength = PasswordRules.strength(_new.text);
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const CompactHeader(),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(AppSpacing.l, AppSpacing.l, AppSpacing.l, AppSpacing.xl),
                children: [
                  const Text('Новий пароль', style: AppTextStyles.display),
                  const SizedBox(height: 10),
                  const Text('Після зміни ми попросимо увійти знову на інших пристроях.', style: AppTextStyles.secondary),
                  const SizedBox(height: 24),
                  AppTextField(label: 'Поточний пароль', icon: 'lock', controller: _current, isPassword: true),
                  const SizedBox(height: 14),
                  AppTextField(label: 'Новий пароль', icon: 'key-round', controller: _new, isPassword: true),
                  const SizedBox(height: 10),
                  StrengthBar(level: strength),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Text(_new.text.isEmpty ? ' ' : PasswordRules.label(strength),
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: strength >= 3 ? AppColors.ok : AppColors.ink2)),
                      const Spacer(),
                      Text('$strength / 4', style: AppTextStyles.mono(size: 13).copyWith(letterSpacing: 0)),
                    ],
                  ),
                  const SizedBox(height: 14),
                  AppTextField(label: 'Повторіть пароль', icon: 'key-round', controller: _repeat, isPassword: true),
                  const SizedBox(height: 18),
                  _Requirements(rules: _rules),
                  const SizedBox(height: 24),
                  AppButton(label: 'Зберегти пароль', onPressed: _canSave ? _save : null),
                  const SizedBox(height: 8),
                  Center(
                    child: TextButton(
                      onPressed: () {},
                      style: TextButton.styleFrom(foregroundColor: AppColors.ink2),
                      child: const Text('Забули поточний пароль?', style: TextStyle(fontWeight: FontWeight.w600)),
                    ),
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

class _Requirements extends StatelessWidget {
  const _Requirements({required this.rules});

  final List<(String, bool)> rules;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.card),
          border: Border.all(color: AppColors.line),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const MonoLabel('Вимоги до пароля', size: 10),
            const SizedBox(height: 8),
            for (final (text, ok) in rules)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      width: 20,
                      height: 20,
                      decoration: BoxDecoration(
                        color: ok ? AppColors.ok : AppColors.surface,
                        shape: BoxShape.circle,
                        border: ok ? null : Border.all(color: AppColors.ink3, width: 1.5),
                      ),
                      child: ok ? const Center(child: AppIcon('check', size: 12, color: Colors.white)) : null,
                    ),
                    const SizedBox(width: 12),
                    Text(text, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: ok ? AppColors.ink : AppColors.ink2)),
                  ],
                ),
              ),
          ],
        ),
      );
}
