import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../core/forms/validators.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_icon.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/labels.dart';
import '../../core/widgets/user_avatar.dart';

// вибір фото: готові аватарки або своє https-посилання.
// завантаження файлів у storage буде в лр6
abstract final class PhotoPicker {
  static const presets = [
    'https://api.dicebear.com/9.x/notionists/png?seed=Polytsia1&backgroundColor=d9e3ef&size=256',
    'https://api.dicebear.com/9.x/notionists/png?seed=Polytsia2&backgroundColor=dce5d5&size=256',
    'https://api.dicebear.com/9.x/notionists/png?seed=Polytsia3&backgroundColor=e3deee&size=256',
    'https://api.dicebear.com/9.x/notionists/png?seed=Polytsia4&backgroundColor=f2dcd3&size=256',
    'https://api.dicebear.com/9.x/notionists/png?seed=Polytsia5&backgroundColor=ede2cf&size=256',
    'https://api.dicebear.com/9.x/notionists/png?seed=Polytsia6&backgroundColor=ffe4da&size=256',
  ];

  // повертає нове посилання, '' якщо фото прибрали, null якщо скасували
  static Future<String?> pick(BuildContext context, {String? current}) => showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.paper,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (_) => _PickerSheet(current: current),
  );
}

class _PickerSheet extends StatelessWidget {
  const _PickerSheet({this.current});

  final String? current;

  Future<void> _custom(BuildContext context) async {
    final url = await showDialog<String>(context: context, builder: (_) => const _UrlDialog());
    if (url != null && context.mounted) Navigator.pop(context, url);
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.l, 12, AppSpacing.l, AppSpacing.l),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 36,
              height: 5,
              decoration: BoxDecoration(color: AppColors.line, borderRadius: BorderRadius.circular(3)),
            ),
          ),
          const SizedBox(height: 16),
          const Text('Фото профілю', style: AppTextStyles.cardTitle),
          const SizedBox(height: 4),
          const Text('Виберіть аватарку або вставте посилання на своє фото', style: AppTextStyles.small),
          const SizedBox(height: 16),
          GridView.count(
            crossAxisCount: 3,
            shrinkWrap: true,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            physics: const NeverScrollableScrollPhysics(),
            children: [
              for (final url in PhotoPicker.presets)
                Semantics(
                  button: true,
                  selected: url == current,
                  label: 'Аватарка',
                  child: GestureDetector(
                    onTap: () => Navigator.pop(context, url),
                    child: Container(
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: url == current ? AppColors.accent : Colors.transparent, width: 2.5),
                      ),
                      child: LayoutBuilder(
                        builder: (_, c) => UserAvatar(initials: '', photoUrl: url, size: c.maxWidth),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          AppButton(
            label: 'Своє посилання',
            icon: 'link',
            variant: AppButtonVariant.ghost,
            onPressed: () => _custom(context),
          ),
          if (current != null) ...[
            const SizedBox(height: 10),
            AppButton(
              label: 'Видалити фото',
              icon: 'trash-2',
              variant: AppButtonVariant.danger,
              onPressed: () => Navigator.pop(context, ''),
            ),
          ],
        ],
      ),
    ),
  );
}

// своє посилання з попереднім переглядом
class _UrlDialog extends StatefulWidget {
  const _UrlDialog();

  @override
  State<_UrlDialog> createState() => _UrlDialogState();
}

class _UrlDialogState extends State<_UrlDialog> {
  final _formKey = GlobalKey<FormState>();
  final _url = TextEditingController();
  String? _preview;
  bool _broken = false;

  @override
  void dispose() {
    _url.dispose();
    super.dispose();
  }

  void _show() {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _preview = _url.text.trim();
      _broken = false;
    });
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    backgroundColor: AppColors.paper,
    title: const Text('Посилання на фото', style: AppTextStyles.cardTitle),
    content: Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppTextField(
            label: 'Https-посилання',
            hint: 'https://…/photo.jpg',
            icon: 'link',
            controller: _url,
            keyboardType: TextInputType.url,
            validator: Validators.httpsUrl,
            onChanged: (_) => setState(() => _preview = null),
            onSubmitted: (_) => _show(),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 96,
            child: _preview == null
                ? const Center(child: MonoLabel('Тут буде прев’ю'))
                : ClipOval(
                    child: Image.network(
                      _preview!,
                      width: 96,
                      height: 96,
                      fit: BoxFit.cover,
                      loadingBuilder: (_, child, p) =>
                          p == null ? child : const Center(child: CupertinoActivityIndicator()),
                      errorBuilder: (_, _, _) {
                        if (!_broken) {
                          WidgetsBinding.instance.addPostFrameCallback((_) => setState(() => _broken = true));
                        }
                        return const SizedBox(
                          width: 96,
                          height: 96,
                          child: Center(child: AppIcon('triangle-alert', color: AppColors.bad)),
                        );
                      },
                    ),
                  ),
          ),
          if (_broken)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text('Не вдалося завантажити зображення', style: TextStyle(color: AppColors.bad, fontSize: 13)),
            ),
        ],
      ),
    ),
    actions: [
      TextButton(onPressed: () => Navigator.pop(context), child: const Text('Скасувати')),
      if (_preview == null || _broken)
        TextButton(onPressed: _show, child: const Text('Переглянути'))
      else
        TextButton(
          onPressed: () => Navigator.pop(context, _preview),
          child: const Text('Використати', style: TextStyle(fontWeight: FontWeight.w700)),
        ),
    ],
  );
}
