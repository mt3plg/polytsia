import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/routes.dart';
import '../../core/data/mock_data.dart';
import '../../core/data/models.dart';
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
import '../../core/widgets/menu_group.dart';
import '../../core/widgets/screen_header.dart';
import '../../core/widgets/user_avatar.dart';
import 'photo_picker.dart';

// редагування профілю: ім’я і фото йдуть у firebase auth.
// телефон і групу firebase auth не зберігає, тож поки лише показуємо (до firestore)
class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final AppUser _user = context.read<AuthRepository>().currentUser!;
  late final _name = TextEditingController(text: _user.displayName);
  late String? _photoUrl = _user.photoUrl;
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    final url = await PhotoPicker.pick(context, current: _photoUrl);
    if (url != null) setState(() => _photoUrl = url.isEmpty ? null : url);
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await context.read<AuthRepository>().updateProfile(fullName: _name.text, photoUrl: _photoUrl);
      if (!mounted) return;
      context.read<AnalyticsService>().event('profile_updated', {'photo_changed': '${_photoUrl != _user.photoUrl}'});
      await showCupertinoDialog<void>(
        context: context,
        builder: (ctx) => CupertinoAlertDialog(
          title: const Text('Дані збережено'),
          actions: [
            CupertinoDialogAction(
              isDefaultAction: true,
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Добре'),
            ),
          ],
        ),
      );
      if (mounted) Navigator.of(context).pop();
    } on AuthFailure catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final initials = AppUser(uid: '', email: _user.email, displayName: _name.text).initials;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const CompactHeader(title: 'Особисті дані'),
            Expanded(
              child: Form(
                key: _formKey,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(AppSpacing.l, AppSpacing.l, AppSpacing.l, AppSpacing.xl),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _Avatar(initials: initials, photoUrl: _photoUrl, passId: _user.passId, onTap: _pickPhoto),
                      const SizedBox(height: 24),
                      AppTextField(
                        label: 'Ім’я та прізвище',
                        icon: 'user',
                        controller: _name,
                        textInputAction: TextInputAction.done,
                        validator: Validators.fullName,
                        onChanged: (_) => setState(() {}),
                      ),
                      const SizedBox(height: 14),
                      // пошта — це логін, її тут не міняємо
                      AppTextField(label: 'Пошта', icon: 'mail', initialValue: _user.email, readOnly: true),
                      const SizedBox(height: 14),
                      AppTextField(label: 'Телефон', icon: 'phone', initialValue: MockData.user.phone, readOnly: true),
                      const SizedBox(height: 14),
                      AppTextField(
                        label: 'Група',
                        icon: 'graduation-cap',
                        initialValue: MockData.user.group,
                        readOnly: true,
                      ),
                      const SizedBox(height: 8),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 2),
                        child: Text(
                          'Телефон і група поки лише для перегляду.',
                          style: AppTextStyles.small.copyWith(color: AppColors.ink3),
                        ),
                      ),
                      const SizedBox(height: 24),
                      const Padding(padding: EdgeInsets.only(left: 2, bottom: 8), child: MonoLabel('Безпека')),
                      MenuGroup(
                        children: [
                          MenuRow(
                            icon: 'key-round',
                            label: 'Змінити пароль',
                            onTap: () => Navigator.of(context).pushNamed(AppRoutes.changePassword),
                          ),
                        ],
                      ),
                      if (_error != null) ...[const SizedBox(height: 18), FormMessage(_error!)],
                      const SizedBox(height: 28),
                      AppButton(label: 'Зберегти', loading: _loading, onPressed: _save),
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

class _Avatar extends StatelessWidget {
  const _Avatar({required this.initials, required this.photoUrl, required this.passId, required this.onTap});

  final String initials;
  final String? photoUrl;
  final String passId;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      GestureDetector(
        onTap: onTap,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            UserAvatar(initials: initials, photoUrl: photoUrl, size: 96),
            Positioned(
              right: -2,
              bottom: -2,
              child: Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: AppColors.ink,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.paper, width: 3),
                ),
                child: const Center(child: AppIcon('camera', size: 15, color: Colors.white)),
              ),
            ),
          ],
        ),
      ),
      TextButton(
        onPressed: onTap,
        style: TextButton.styleFrom(foregroundColor: AppColors.accent),
        child: const Text('Змінити фото', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
      ),
      Text('${MockData.user.role} · $passId', style: AppTextStyles.small),
    ],
  );
}
