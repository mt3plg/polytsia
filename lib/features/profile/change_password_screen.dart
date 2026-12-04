import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/forms/validators.dart';
import '../../core/services/analytics_service.dart';
import '../../core/services/auth_repository.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_icon.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/form_message.dart';
import '../../core/widgets/labels.dart';
import '../../core/widgets/screen_header.dart';
import '../../app/routes.dart';
import '../auth/password_rules.dart';
import '../auth/password_strength.dart';

// зміна пароля: спершу повторний вхід поточним паролем, потім updatePassword
class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _new = TextEditingController();
  final _repeat = TextEditingController();
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    for (final c in [_new, _repeat]) {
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

  String? _validateNew(String? v) {
    final base = Validators.newPassword(v);
    if (base != null) return base;
    return v == _current.text ? 'Новий пароль має відрізнятися від поточного' : null;
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    final repo = context.read<AuthRepository>();
    try {
      await repo.changePassword(currentPassword: _current.text, newPassword: _new.text);
      if (!mounted) return;
      context.read<AnalyticsService>().event('password_changed');
      await _alert('Пароль змінено', 'Використовуйте новий пароль під час наступного входу.');
      if (mounted) Navigator.of(context).pop();
    } on AuthFailure catch (e) {
      if (!mounted) return;
      if (e.needsRelogin) {
        // сеанс застарів: виходимо і просимо увійти знову
        await _alert('Потрібно увійти знову', e.message);
        await repo.signOut();
        return;
      }
      final wrongCurrent = e.code == 'invalid-credential' || e.code == 'wrong-password';
      setState(() => _error = wrongCurrent ? 'Поточний пароль неправильний.' : e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _alert(String title, String text) => showCupertinoDialog<void>(
    context: context,
    builder: (ctx) => CupertinoAlertDialog(
      title: Text(title),
      content: Text(text),
      actions: [
        CupertinoDialogAction(isDefaultAction: true, onPressed: () => Navigator.pop(ctx), child: const Text('Добре')),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const CompactHeader(),
            Expanded(
              child: Form(
                key: _formKey,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(AppSpacing.l, AppSpacing.l, AppSpacing.l, AppSpacing.xl),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text('Зміна пароля', style: AppTextStyles.display),
                      const SizedBox(height: 10),
                      const Text('Для безпеки спершу введіть поточний пароль.', style: AppTextStyles.secondary),
                      const SizedBox(height: 24),
                      AppTextField(
                        label: 'Поточний пароль',
                        icon: 'lock',
                        controller: _current,
                        isPassword: true,
                        textInputAction: TextInputAction.next,
                        autofillHints: const [AutofillHints.password],
                        validator: Validators.loginPassword,
                      ),
                      const SizedBox(height: 14),
                      AppTextField(
                        label: 'Новий пароль',
                        icon: 'key-round',
                        controller: _new,
                        isPassword: true,
                        textInputAction: TextInputAction.next,
                        autofillHints: const [AutofillHints.newPassword],
                        validator: _validateNew,
                      ),
                      const SizedBox(height: 10),
                      PasswordStrength(password: _new.text),
                      const SizedBox(height: 14),
                      AppTextField(
                        label: 'Повторіть пароль',
                        icon: 'key-round',
                        controller: _repeat,
                        isPassword: true,
                        textInputAction: TextInputAction.done,
                        validator: Validators.repeat(() => _new.text),
                      ),
                      const SizedBox(height: 18),
                      _Requirements(rules: _rules),
                      if (_error != null) ...[const SizedBox(height: 18), FormMessage(_error!)],
                      const SizedBox(height: 24),
                      AppButton(label: 'Зберегти пароль', loading: _loading, onPressed: _save),
                      const SizedBox(height: 8),
                      Center(
                        child: TextButton(
                          onPressed: () => Navigator.of(context).pushNamed(
                            AppRoutes.forgotPassword,
                            arguments: context.read<AuthRepository>().currentUser?.email,
                          ),
                          style: TextButton.styleFrom(foregroundColor: AppColors.ink2),
                          child: const Text('Забули поточний пароль?', style: TextStyle(fontWeight: FontWeight.w600)),
                        ),
                      ),
                    ],
                  ),
                ),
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
                Text(
                  text,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                    color: ok ? AppColors.ink : AppColors.ink2,
                  ),
                ),
              ],
            ),
          ),
      ],
    ),
  );
}
