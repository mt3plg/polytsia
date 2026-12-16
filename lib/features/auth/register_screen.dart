import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../app/routes.dart';
import '../../core/data/models/models.dart';
import '../../core/data/repositories/auth_repository.dart';
import '../../core/data/repositories/media_repository.dart';
import '../../core/data/repositories/profile_repository.dart';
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
import '../../core/widgets/screen_header.dart';
import '../../core/widgets/user_avatar.dart';
import '../profile/photo_picker.dart';
import 'bloc/register_bloc.dart';
import 'password_strength.dart';

// реєстрація: акаунт — у firebase auth, роль і телефон — у локальний профіль. усе через RegisterBloc
class RegisterScreen extends StatelessWidget {
  const RegisterScreen({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (context) => RegisterBloc(
      authRepository: context.read<AuthRepository>(),
      profileRepository: context.read<ProfileRepository>(),
      mediaRepository: context.read<MediaRepository>(),
      analytics: context.read<AnalyticsService>(),
    ),
    child: const _RegisterView(),
  );
}

class _RegisterView extends StatefulWidget {
  const _RegisterView();

  @override
  State<_RegisterView> createState() => _RegisterViewState();
}

class _RegisterViewState extends State<_RegisterView> {
  // ключ живе в стані, а не в build, інакше форма губила б введене
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  final _repeat = TextEditingController();

  @override
  void initState() {
    super.initState();
    // смужка надійності оновлюється під час введення
    _password.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    for (final c in [_name, _email, _phone, _password, _repeat]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    final bloc = context.read<RegisterBloc>();
    final choice = await PhotoPicker.pick(context, canRemove: bloc.state.photoPath != null, title: 'Фото профілю');
    switch (choice) {
      case PhotoPicked(:final localPath):
        bloc.add(RegisterPhotoChanged(localPath));
      case PhotoCleared():
        bloc.add(const RegisterPhotoChanged(null));
      case null:
        break;
    }
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    context.read<RegisterBloc>().add(
      RegisterSubmitted(fullName: _name.text, email: _email.text, phone: _phone.text, password: _password.text),
    );
  }

  Future<void> _onSuccess(BuildContext context, RegisterState state) async {
    await showCupertinoDialog<void>(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: const Text('Акаунт створено'),
        content: Text(
          'Ми надіслали лист для підтвердження на ${state.email}.'
          '${state.warning == null ? '' : '\n\n${state.warning}'}',
        ),
        actions: [
          CupertinoDialogAction(isDefaultAction: true, onPressed: () => Navigator.pop(ctx), child: const Text('Добре')),
        ],
      ),
    );
    if (context.mounted) Navigator.of(context).pushNamedAndRemoveUntil(AppRoutes.home, (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<RegisterBloc, RegisterState>(
      listenWhen: (prev, next) => prev.status != next.status && next.status == RegisterStatus.success,
      listener: _onSuccess,
      builder: (context, state) => Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              const CompactHeader(title: 'Реєстрація'),
              Expanded(
                child: Form(
                  key: _formKey,
                  // не ListView: він знищує поля за екраном, і validate() їх би пропустив
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(AppSpacing.l, AppSpacing.s, AppSpacing.l, AppSpacing.xl),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _PhotoPicker(photoPath: state.photoPath, initials: _initials, onTap: _pickPhoto),
                        const SizedBox(height: 24),
                        const MonoLabel('Я —'),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          children: [
                            for (final role in UserRole.values)
                              ChoicePill(
                                label: role.label,
                                selected: state.role == role,
                                onTap: () => context.read<RegisterBloc>().add(RegisterRoleSelected(role)),
                              ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        AppTextField(
                          label: 'Ім’я та прізвище',
                          icon: 'user',
                          hint: 'Олександр Коваленко',
                          controller: _name,
                          textInputAction: TextInputAction.next,
                          autofillHints: const [AutofillHints.name],
                          validator: Validators.fullName,
                          onChanged: (_) => setState(() {}),
                        ),
                        const SizedBox(height: 14),
                        AppTextField(
                          label: 'Пошта',
                          icon: 'mail',
                          hint: 'name@lpnu.ua',
                          controller: _email,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          autofillHints: const [AutofillHints.email],
                          validator: Validators.email,
                        ),
                        const SizedBox(height: 14),
                        AppTextField(
                          label: 'Телефон',
                          icon: 'phone',
                          hint: '+380',
                          controller: _phone,
                          keyboardType: TextInputType.phone,
                          textInputAction: TextInputAction.next,
                          validator: Validators.phone,
                        ),
                        const SizedBox(height: 14),
                        AppTextField(
                          label: 'Пароль',
                          icon: 'lock',
                          hint: 'Мінімум 8 символів',
                          controller: _password,
                          isPassword: true,
                          textInputAction: TextInputAction.next,
                          autofillHints: const [AutofillHints.newPassword],
                          validator: Validators.newPassword,
                        ),
                        const SizedBox(height: 10),
                        PasswordStrength(password: _password.text),
                        const SizedBox(height: 14),
                        AppTextField(
                          label: 'Повторіть пароль',
                          icon: 'key-round',
                          controller: _repeat,
                          isPassword: true,
                          textInputAction: TextInputAction.done,
                          validator: Validators.repeat(() => _password.text),
                        ),
                        const SizedBox(height: 18),
                        _Agreement(
                          value: state.agreed,
                          onChanged: (_) => context.read<RegisterBloc>().add(const RegisterAgreementToggled()),
                        ),
                        if (state.status == RegisterStatus.failure && state.error != null) ...[
                          const SizedBox(height: 18),
                          FormMessage(state.error!),
                        ],
                        const SizedBox(height: 24),
                        AppButton(
                          label: 'Створити акаунт',
                          loading: state.status == RegisterStatus.loading,
                          onPressed: state.agreed ? _submit : null,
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

  String get _initials => AppUser(uid: '', email: '', displayName: _name.text).initials;
}

class _PhotoPicker extends StatelessWidget {
  const _PhotoPicker({required this.photoPath, required this.initials, required this.onTap});

  final String? photoPath;
  final String initials;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: 'Вибрати фото профілю',
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Row(
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              if (photoPath != null)
                UserAvatar(initials: initials, photoUrl: photoPath, size: 80)
              else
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
                  child: Center(child: AppIcon(photoPath == null ? 'plus' : 'pencil', size: 14, color: Colors.white)),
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
      ),
    ),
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
          child: Text(
            'Погоджуюся з правилами користування спільним обладнанням',
            style: TextStyle(fontSize: 14, height: 1.35),
          ),
        ),
      ],
    ),
  );
}
