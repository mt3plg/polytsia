import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../app/routes.dart';
import '../../core/data/mock_data.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_icon.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/labels.dart';
import '../../core/widgets/menu_group.dart';
import '../../core/widgets/screen_header.dart';

// редагування профілю: фото, дані і вхід у зміну пароля. зберігає поки лише на око
class EditProfileScreen extends StatelessWidget {
  const EditProfileScreen({super.key});

  Future<void> _save(BuildContext context) async {
    FocusScope.of(context).unfocus();
    await showCupertinoDialog<void>(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: const Text('Дані збережено'),
        actions: [
          CupertinoDialogAction(isDefaultAction: true, onPressed: () => Navigator.pop(ctx), child: const Text('Добре')),
        ],
      ),
    );
    if (context.mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    const user = MockData.user;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const CompactHeader(title: 'Особисті дані'),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(AppSpacing.l, AppSpacing.l, AppSpacing.l, AppSpacing.xl),
                children: [
                  const _Avatar(),
                  const SizedBox(height: 24),
                  AppTextField(
                    label: 'Ім’я та прізвище',
                    icon: 'user',
                    initialValue: user.fullName,
                    textInputAction: TextInputAction.next,
                  ),
                  const SizedBox(height: 14),
                  AppTextField(
                    label: 'Пошта',
                    icon: 'mail',
                    initialValue: user.email,
                    keyboardType: TextInputType.emailAddress,
                  ),
                  const SizedBox(height: 14),
                  AppTextField(
                    label: 'Телефон',
                    icon: 'phone',
                    initialValue: user.phone,
                    keyboardType: TextInputType.phone,
                  ),
                  const SizedBox(height: 14),
                  AppTextField(label: 'Група', icon: 'graduation-cap', initialValue: user.group),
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
                  const SizedBox(height: 28),
                  AppButton(label: 'Зберегти', onPressed: () => _save(context)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar();

  // і аватарка, і «змінити фото» відкривають одне меню. камери поки нема
  void _pickPhoto(BuildContext context) => showCupertinoModalPopup<void>(
    context: context,
    builder: (ctx) => CupertinoActionSheet(
      title: const Text('Фото профілю'),
      actions: [
        CupertinoActionSheetAction(onPressed: () => Navigator.pop(ctx), child: const Text('Зробити фото')),
        CupertinoActionSheetAction(onPressed: () => Navigator.pop(ctx), child: const Text('Вибрати з галереї')),
        CupertinoActionSheetAction(
          isDestructiveAction: true,
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Видалити фото'),
        ),
      ],
      cancelButton: CupertinoActionSheetAction(onPressed: () => Navigator.pop(ctx), child: const Text('Скасувати')),
    ),
  );

  @override
  Widget build(BuildContext context) => Column(
    children: [
      GestureDetector(
        onTap: () => _pickPhoto(context),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              width: 96,
              height: 96,
              decoration: const BoxDecoration(color: AppColors.accent, shape: BoxShape.circle),
              alignment: Alignment.center,
              child: Text(
                MockData.user.initials,
                style: const TextStyle(color: Colors.white, fontSize: 34, fontWeight: FontWeight.w800),
              ),
            ),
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
        onPressed: () => _pickPhoto(context),
        style: TextButton.styleFrom(foregroundColor: AppColors.accent),
        child: const Text('Змінити фото', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
      ),
      Text('${MockData.user.role} · ${MockData.user.passId}', style: AppTextStyles.small),
    ],
  );
}
