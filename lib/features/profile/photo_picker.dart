import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/data/repositories/data_failure.dart';
import '../../core/services/photo_source.dart';
import '../../core/widgets/notice.dart';

// що вибрав користувач: новий файл на пристрої або прибрати фото
sealed class PhotoChoice {
  const PhotoChoice();
}

final class PhotoPicked extends PhotoChoice {
  const PhotoPicked(this.localPath);

  final String localPath;
}

final class PhotoCleared extends PhotoChoice {
  const PhotoCleared();
}

// фв-14: фото з камери або галереї через системний аркуш дій.
// дозвіл на камеру чи фото запитує сама ios під час першого звернення
abstract final class PhotoPicker {
  // null — користувач передумав
  static Future<PhotoChoice?> pick(BuildContext context, {required bool canRemove, String title = 'Фото'}) async {
    final source = context.read<PhotoSource>();
    final origin = await showCupertinoModalPopup<Object>(
      context: context,
      builder: (ctx) => CupertinoActionSheet(
        title: Text(title),
        actions: [
          CupertinoActionSheetAction(
            onPressed: () => Navigator.pop(ctx, PhotoOrigin.camera),
            child: const Text('Зробити фото'),
          ),
          CupertinoActionSheetAction(
            onPressed: () => Navigator.pop(ctx, PhotoOrigin.gallery),
            child: const Text('Вибрати з галереї'),
          ),
          if (canRemove)
            CupertinoActionSheetAction(
              isDestructiveAction: true,
              onPressed: () => Navigator.pop(ctx, const PhotoCleared()),
              child: const Text('Прибрати фото'),
            ),
        ],
        cancelButton: CupertinoActionSheetAction(onPressed: () => Navigator.pop(ctx), child: const Text('Скасувати')),
      ),
    );
    if (origin is PhotoCleared) return origin;
    if (origin is! PhotoOrigin) return null;
    try {
      final path = await source.pick(origin);
      return path == null ? null : PhotoPicked(path);
    } on DataFailure catch (e) {
      if (context.mounted) showNotice(context, e.message, error: true);
      return null;
    }
  }
}
