import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/routes.dart';
import '../../core/forms/validators.dart';
import '../../core/services/analytics_service.dart';
import '../../core/services/auth_repository.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/equipment_illustration.dart';
import '../../core/widgets/form_message.dart';
import '../../core/widgets/polytsia_logo.dart';

// вхід через firebase: форма перевіряє поля, репозиторій перевіряє пароль
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await context.read<AuthRepository>().signIn(email: _email.text, password: _password.text);
      if (!mounted) return;
      context.read<AnalyticsService>().login();
      Navigator.of(context).pushNamedAndRemoveUntil(AppRoutes.home, (_) => false);
    } on AuthFailure catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: AutofillGroup(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(AppSpacing.l, AppSpacing.l, AppSpacing.l, AppSpacing.xl),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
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
                  AppTextField(
                    label: 'Пошта',
                    hint: 'name@lpnu.ua',
                    icon: 'mail',
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    autofillHints: const [AutofillHints.email],
                    validator: Validators.email,
                  ),
                  const SizedBox(height: 14),
                  AppTextField(
                    label: 'Пароль',
                    hint: '••••••••',
                    icon: 'lock',
                    controller: _password,
                    isPassword: true,
                    textInputAction: TextInputAction.done,
                    autofillHints: const [AutofillHints.password],
                    validator: Validators.loginPassword,
                    onSubmitted: (_) => _signIn(),
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      // пошту з поля передаємо далі, щоб не вводити двічі
                      onPressed: () =>
                          Navigator.of(context).pushNamed(AppRoutes.forgotPassword, arguments: _email.text),
                      style: TextButton.styleFrom(foregroundColor: AppColors.ink),
                      child: const Text('Забули пароль?', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
                    ),
                  ),
                  if (_error != null) ...[FormMessage(_error!), const SizedBox(height: 12)],
                  const SizedBox(height: 4),
                  AppButton(label: 'Увійти', loading: _loading, onPressed: _signIn),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text('Немає акаунта?', style: AppTextStyles.secondary),
                      TextButton(
                        onPressed: () => Navigator.of(context).pushNamed(AppRoutes.register),
                        style: TextButton.styleFrom(foregroundColor: AppColors.accent),
                        child: const Text(
                          'Зареєструватися',
                          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// полиця з трьома штуками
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
                for (final (kind, bg) in items)
                  EquipmentIllustration(kind: kind, background: bg, size: size, radius: 20),
              ],
            ),
            const SizedBox(height: 8),
            Container(
              height: 5,
              decoration: BoxDecoration(color: AppColors.ink, borderRadius: BorderRadius.circular(3)),
            ),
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
