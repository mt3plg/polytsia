import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../app/routes.dart';
import '../../core/data/repositories/auth_repository.dart';
import '../../core/forms/validators.dart';
import '../../core/services/analytics_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_icon.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/form_message.dart';
import '../../core/widgets/labels.dart';
import '../../core/widgets/notice.dart';
import '../../core/widgets/screen_header.dart';
import '../auth/password_rules.dart';
import '../auth/password_strength.dart';
import 'bloc/change_password_cubit.dart';

// зміна пароля: ChangePasswordCubit спершу повторно автентифікує поточним паролем, потім змінює
class ChangePasswordScreen extends StatelessWidget {
  const ChangePasswordScreen({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (context) =>
        ChangePasswordCubit(repository: context.read<AuthRepository>(), analytics: context.read<AnalyticsService>()),
    child: const _ChangePasswordView(),
  );
}

class _ChangePasswordView extends StatefulWidget {
  const _ChangePasswordView();

  @override
  State<_ChangePasswordView> createState() => _ChangePasswordViewState();
}

class _ChangePasswordViewState extends State<_ChangePasswordView> {
  final _formKey = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _new = TextEditingController();
  final _repeat = TextEditingController();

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

  void _save() {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    context.read<ChangePasswordCubit>().submit(current: _current.text, next: _new.text);
  }

  Future<void> _onResult(BuildContext context, ChangePasswordState state) async {
    final cubit = context.read<ChangePasswordCubit>();
    if (state.status == ChangePasswordStatus.success) {
      await showInfo(context, 'Пароль змінено', 'Використовуйте новий пароль під час наступного входу.');
      if (context.mounted) Navigator.of(context).pop();
    } else if (state.status == ChangePasswordStatus.needsRelogin) {
      // сеанс застарів: виходимо і просимо увійти знову
      await showInfo(context, 'Потрібно увійти знову', state.error);
      await cubit.signOut();
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ChangePasswordCubit, ChangePasswordState>(
      listenWhen: (prev, next) =>
          prev.status != next.status &&
          (next.status == ChangePasswordStatus.success || next.status == ChangePasswordStatus.needsRelogin),
      listener: _onResult,
      builder: (context, state) => Scaffold(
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
                        if (state.status == ChangePasswordStatus.failure && state.error != null) ...[
                          const SizedBox(height: 18),
                          FormMessage(state.error!),
                        ],
                        const SizedBox(height: 24),
                        AppButton(
                          label: 'Зберегти пароль',
                          loading: state.status == ChangePasswordStatus.loading,
                          onPressed: _save,
                        ),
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
