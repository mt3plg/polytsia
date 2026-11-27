import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/data/mock_data.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_icon.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/round_icon_button.dart';

// відновлення пароля, лист насправді не шлеться
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  static const _resendDelay = 60;
  bool _sent = false;
  int _secondsLeft = 0;
  Timer? _timer;

  void _send() {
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
    super.dispose();
  }

  String get _countdown => '0:${_secondsLeft.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(AppSpacing.l, AppSpacing.s, AppSpacing.l, AppSpacing.xl),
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
              initialValue: MockData.user.email,
              keyboardType: TextInputType.emailAddress,
            ),
            const SizedBox(height: 18),
            AppButton(label: 'Надіслати посилання', onPressed: _sent ? null : _send),
            if (_sent) ...[
              const SizedBox(height: 24),
              const _SentCard(),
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
                    : TextButton(onPressed: _send, child: const Text('Надіслати ще раз')),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SentCard extends StatelessWidget {
  const _SentCard();

  @override
  Widget build(BuildContext context) {
    const steps = ['Відкрийте лист від «Полиця»', 'Перейдіть за посиланням (діє 30 хв)', 'Задайте новий пароль'];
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
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Лист надіслано', style: AppTextStyles.cardTitle),
                  Text(MockData.user.email, style: AppTextStyles.mono(size: 12).copyWith(letterSpacing: 0)),
                ],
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
