import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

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
import '../../core/widgets/round_icon_button.dart';
import 'bloc/forgot_password_cubit.dart';

// відновлення пароля: firebase шле лист із посиланням, cubit рахує час до повторного листа
class ForgotPasswordScreen extends StatelessWidget {
  const ForgotPasswordScreen({super.key, this.initialEmail});

  final String? initialEmail;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (context) =>
        ForgotPasswordCubit(repository: context.read<AuthRepository>(), analytics: context.read<AnalyticsService>()),
    child: _ForgotView(initialEmail: initialEmail),
  );
}

class _ForgotView extends StatefulWidget {
  const _ForgotView({this.initialEmail});

  final String? initialEmail;

  @override
  State<_ForgotView> createState() => _ForgotViewState();
}

class _ForgotViewState extends State<_ForgotView> {
  final _formKey = GlobalKey<FormState>();
  late final _email = TextEditingController(text: widget.initialEmail);

  void _send() {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    context.read<ForgotPasswordCubit>().send(_email.text);
  }

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ForgotPasswordCubit, ForgotPasswordState>(
      builder: (context, state) => Scaffold(
        body: SafeArea(
          child: Form(
            key: _formKey,
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(AppSpacing.l, AppSpacing.s, AppSpacing.l, AppSpacing.xl),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Align(alignment: Alignment.centerLeft, child: BackRoundButton()),
                  const SizedBox(height: 28),
                  const Text('Відновлення\nпароля', style: AppTextStyles.display),
                  const SizedBox(height: 12),
                  const Text(
                    'Введіть пошту, на яку зареєстровано акаунт. Надішлемо посилання для нового пароля.',
                    style: AppTextStyles.secondary,
                  ),
                  const SizedBox(height: 24),
                  AppTextField(
                    label: 'Пошта',
                    icon: 'mail',
                    hint: 'name@lpnu.ua',
                    controller: _email,
                    readOnly: state.wasSent,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.send,
                    validator: Validators.email,
                    onSubmitted: (_) => _send(),
                  ),
                  if (state.error != null) ...[const SizedBox(height: 14), FormMessage(state.error!)],
                  const SizedBox(height: 18),
                  AppButton(
                    label: 'Надіслати посилання',
                    loading: state.status == ForgotStatus.loading && !state.wasSent,
                    onPressed: state.wasSent ? null : _send,
                  ),
                  if (state.wasSent) ...[
                    const SizedBox(height: 24),
                    _SentCard(email: state.email),
                    const SizedBox(height: 18),
                    Center(
                      child: state.secondsLeft > 0
                          ? Text.rich(
                              TextSpan(
                                style: AppTextStyles.secondary,
                                children: [
                                  const TextSpan(text: 'Надіслати ще раз через '),
                                  TextSpan(
                                    text: state.countdown,
                                    style: AppTextStyles.mono(size: 15, color: AppColors.ink),
                                  ),
                                ],
                              ),
                            )
                          : TextButton(
                              onPressed: state.canResend
                                  ? () => context.read<ForgotPasswordCubit>().send(state.email)
                                  : null,
                              child: const Text('Надіслати ще раз'),
                            ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SentCard extends StatelessWidget {
  const _SentCard({required this.email});

  final String email;

  @override
  Widget build(BuildContext context) {
    const steps = ['Відкрийте лист (перевірте «Спам»)', 'Перейдіть за посиланням', 'Задайте новий пароль і увійдіть'];
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.pass),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: const BoxDecoration(color: AppColors.ok, shape: BoxShape.circle),
                child: const Center(child: AppIcon('check', size: 20, color: Colors.white)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Лист надіслано', style: AppTextStyles.cardTitle),
                    Text(
                      email,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.mono(size: 12).copyWith(letterSpacing: 0),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const Divider(height: 28, color: AppColors.line),
          for (var i = 0; i < steps.length; i++)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  Container(
                    width: 26,
                    height: 26,
                    decoration: BoxDecoration(
                      color: AppColors.paper,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.line),
                    ),
                    child: Center(
                      child: Text(
                        '${i + 1}',
                        style: AppTextStyles.mono(size: 12, color: AppColors.ink, weight: FontWeight.w700),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(steps[i], style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
