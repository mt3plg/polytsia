import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

// коротке повідомлення внизу: чорне — гаразд, червоне — не вдалося
void showNotice(BuildContext context, String text, {bool error = false}) =>
    showNoticeOn(ScaffoldMessenger.of(context), text, error: error);

// те саме, коли під рукою не context, а сам месенджер (слухач у корені застосунку)
void showNoticeOn(ScaffoldMessengerState? messenger, String text, {bool error = false}) {
  messenger
    ?..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(text),
        behavior: SnackBarBehavior.floating,
        backgroundColor: error ? AppColors.bad : AppColors.ink,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        duration: const Duration(seconds: 3),
      ),
    );
}

// системний аркуш дій для небезпечної дії: «Скасувати бронювання?» / «Залишити»
Future<bool> confirmDestructive(
  BuildContext context, {
  required String title,
  required String message,
  required String confirm,
  String cancel = 'Залишити',
  Widget? leading,
}) async {
  final ok = await showCupertinoModalPopup<bool>(
    context: context,
    builder: (ctx) => CupertinoActionSheet(
      title: Column(
        children: [
          if (leading != null) ...[leading, const SizedBox(height: 12)],
          Text(
            title,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.ink),
          ),
        ],
      ),
      message: Text(message, style: AppTextStyles.secondary),
      actions: [
        CupertinoActionSheetAction(
          isDestructiveAction: true,
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(confirm),
        ),
      ],
      cancelButton: CupertinoActionSheetAction(
        isDefaultAction: true,
        onPressed: () => Navigator.pop(ctx, false),
        child: Text(cancel),
      ),
    ),
  );
  return ok ?? false;
}

// просте вікно «гаразд»
Future<void> showInfo(BuildContext context, String title, [String? text]) => showCupertinoDialog<void>(
  context: context,
  builder: (ctx) => CupertinoAlertDialog(
    title: Text(title),
    content: text == null ? null : Text(text),
    actions: [
      CupertinoDialogAction(isDefaultAction: true, onPressed: () => Navigator.pop(ctx), child: const Text('Добре')),
    ],
  ),
);
