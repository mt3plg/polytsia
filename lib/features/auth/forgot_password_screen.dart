import 'dart:async';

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
import '../../core/widgets/round_icon_button.dart';

// відновлення пароля: firebase шле лист із посиланням
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key, this.initialEmail});

  final String? initialEmail;

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  static const _resendDelay = 60;
  final _formKey = GlobalKey<FormState>();
  late final _email = TextEditingController(text: widget.initialEmail);
  bool _sent = false;
  bool _loading = false;
  String? _error;
  int _secondsLeft = 0;
  Timer? _timer;

  Future<void> _send() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await context.read<AuthRepository>().sendPasswordReset(email: _email.text);
      if (!mounted) return;
      context.read<AnalyticsService>().event('password_reset_requested');
      _startTimer();
    } on AuthFailure catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _startTimer() {
    _timer?.cancel();
    setState(() {
      _sent = true;
      _secondsLeft = _resendDelay;
    });
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_secondsLeft <= 1) t.cancel();
      setState(() => _secondsLeft--);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _email.dispose();
    super.dispose();
  }

  // 60 → «1:00», 59 → «0:59»
  String get _countdown => '${_secondsLeft ~/ 60}:${(_secondsLeft % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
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
                  readOnly: _sent,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.send,
                  validator: Validators.email,
                  onSubmitted: (_) => _send(),
                ),
                if (_error != null) ...[const SizedBox(height: 14), FormMessage(_error!)],
                const SizedBox(height: 18),
                AppButton(label: 'Надіслати посилання', loading: _loading, onPressed: _sent ? null : _send),
                if (_sent) ...[
                  const SizedBox(height: 24),
                  _SentCard(email: _email.text.trim()),
                  const SizedBox(height: 18),
                  Center(
                    child: _secondsLeft > 0
                        ? Text.rich(
                            TextSpan(
                              style: AppTextStyles.secondary,
                              children: [
                                const TextSpan(text: 'Надіслати ще раз через '),
                                TextSpan(
                                  text: _countdown,
                                  style: AppTextStyles.mono(size: 15, color: AppColors.ink),
                                ),
                              ],
                            ),
                          )
                        : TextButton(onPressed: _loading ? null : _send, child: const Text('Надіслати ще раз')),
                  ),
                ],
              ],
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
