import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../app/routes.dart';
import '../../core/data/models/models.dart';
import '../../core/forms/validators.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_icon.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/form_message.dart';
import '../../core/widgets/labels.dart';
import '../../core/widgets/menu_group.dart';
import '../../core/widgets/notice.dart';
import '../../core/widgets/screen_header.dart';
import '../../core/widgets/user_avatar.dart';
import 'bloc/profile_bloc.dart';
import 'photo_picker.dart';

// редагування профілю: ім’я і фото йдуть у firebase auth, телефон і група — у локальний профіль.
// сам запис робить ProfileBloc, екран лише збирає дані й показує стан
class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final ProfileState _initial = context.read<ProfileBloc>().state;
  late final AppUser _user = _initial.user!;
  late final _name = TextEditingController(text: _user.displayName);
  late final _phone = TextEditingController(text: _initial.details.phone);
  late final _group = TextEditingController(text: _initial.details.group);
  // що показувати в аватарці: нове фото з пристрою або поточне зі сховища
  late String? _photoUrl = _user.photoUrl;

  // вибране, але ще не збережене фото; у сховище піде разом з рештою даних
  String? _newPhotoPath;
  bool _removePhoto = false;

  @override
  void dispose() {
    for (final c in [_name, _phone, _group]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    final choice = await PhotoPicker.pick(context, canRemove: _photoUrl != null, title: 'Фото профілю');
    if (!mounted || choice == null) return;
    setState(() {
      switch (choice) {
        case PhotoPicked(:final localPath):
          _newPhotoPath = _photoUrl = localPath;
          _removePhoto = false;
        case PhotoCleared():
          _newPhotoPath = _photoUrl = null;
          _removePhoto = true;
      }
    });
  }

  void _save() {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    context.read<ProfileBloc>().add(
      ProfileSaveRequested(
        fullName: _name.text,
        phone: _phone.text,
        group: _group.text,
        newPhotoPath: _newPhotoPath,
        removePhoto: _removePhoto,
      ),
    );
  }

  Future<void> _onSaved(BuildContext context, ProfileState _) async {
    await showInfo(context, 'Дані збережено');
    if (context.mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final initials = AppUser(uid: '', email: _user.email, displayName: _name.text).initials;
    return BlocConsumer<ProfileBloc, ProfileState>(
      listenWhen: (prev, next) => prev.status != next.status && next.status == ProfileStatus.saved,
      listener: _onSaved,
      builder: (context, state) => Scaffold(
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
                        _Avatar(
                          initials: initials,
                          photoUrl: _photoUrl,
                          caption: '${state.details.role.label.toLowerCase()} · ${_user.passId}',
                          onTap: _pickPhoto,
                        ),
                        const SizedBox(height: 24),
                        AppTextField(
                          label: 'Ім’я та прізвище',
                          icon: 'user',
                          controller: _name,
                          textInputAction: TextInputAction.next,
                          validator: Validators.fullName,
                          onChanged: (_) => setState(() {}),
                        ),
                        const SizedBox(height: 14),
                        // пошта — це логін, її тут не міняємо
                        AppTextField(label: 'Пошта', icon: 'mail', initialValue: _user.email, readOnly: true),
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
                          label: 'Група або підрозділ',
                          icon: 'graduation-cap',
                          hint: 'ПЗ-33',
                          controller: _group,
                          textInputAction: TextInputAction.done,
                          validator: Validators.group,
                          onSubmitted: (_) => _save(),
                        ),
                        const SizedBox(height: 8),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 2),
                          child: Text(
                            'Роль змінює лише лаборант кафедри.',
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
                        if (state.status == ProfileStatus.failure && state.error != null) ...[
                          const SizedBox(height: 18),
                          FormMessage(state.error!),
                        ],
                        const SizedBox(height: 28),
                        AppButton(label: 'Зберегти', loading: state.status == ProfileStatus.saving, onPressed: _save),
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

class _Avatar extends StatelessWidget {
  const _Avatar({required this.initials, required this.photoUrl, required this.caption, required this.onTap});

  final String initials;
  final String? photoUrl;
  final String caption;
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
      Text(caption, style: AppTextStyles.small),
    ],
  );
}
