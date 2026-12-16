import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../app/routes.dart';
import '../../core/data/repositories/auth_repository.dart';
import '../../core/data/storage/preferences_store.dart';
import '../../core/forms/validators.dart';
import '../../core/services/analytics_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/equipment_illustration.dart';
import '../../core/widgets/form_message.dart';
import '../../core/widgets/polytsia_logo.dart';
import 'bloc/login_bloc.dart';

// вхід: форма перевіряє поля, LoginBloc ходить у репозиторій і каже, що показати
class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (context) => LoginBloc(
      repository: context.read<AuthRepository>(),
      preferences: context.read<PreferencesStore>(),
      analytics: context.read<AnalyticsService>(),
    ),
    child: const _LoginView(),
  );
}

class _LoginView extends StatefulWidget {
  const _LoginView();

  @override
  State<_LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<_LoginView> {
  final _formKey = GlobalKey<FormState>();
  // пошта з минулого входу лежить у shared_preferences
  late final _email = TextEditingController(text: context.read<LoginBloc>().rememberedEmail);
  final _password = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _signIn() {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    context.read<LoginBloc>().add(LoginSubmitted(email: _email.text, password: _password.text));
  }

  void _dismissError(String _) => context.read<LoginBloc>().add(const LoginErrorDismissed());

  @override
  Widget build(BuildContext context) {
    // разова дія на успіх — у слухачі, а не в build
    return BlocListener<LoginBloc, LoginState>(
      listenWhen: (_, next) => next is LoginSuccess,
      listener: (context, _) => Navigator.of(context).pushNamedAndRemoveUntil(AppRoutes.home, (_) => false),
      child: Scaffold(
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
                      onChanged: _dismissError,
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
                      onChanged: _dismissError,
                      onSubmitted: (_) => _signIn(),
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        // пошту з поля передаємо далі, щоб не вводити двічі
                        onPressed: () =>
                            Navigator.of(context).pushNamed(AppRoutes.forgotPassword, arguments: _email.text),
                        style: TextButton.styleFrom(foregroundColor: AppColors.ink),
                        child: const Text(
                          'Забули пароль?',
                          style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
                        ),
                      ),
                    ),
                    // перебудовується лише ця частина: помилка і кнопка
                    BlocBuilder<LoginBloc, LoginState>(
                      builder: (context, state) => Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (state is LoginFailure) ...[FormMessage(state.message), const SizedBox(height: 12)],
                          const SizedBox(height: 4),
                          AppButton(label: 'Увійти', loading: state is LoginLoading, onPressed: _signIn),
                        ],
                      ),
                    ),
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
