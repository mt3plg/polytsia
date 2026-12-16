import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../data/repositories/data_failure.dart';
import '../services/photo_processing.dart';

enum PhotoOrigin { camera, gallery }

// звідки береться фото: у застосунку — камера і галерея через image_picker, у тестах — підміна
abstract interface class PhotoSource {
  // шлях до вибраного файлу на пристрої або null, якщо користувач передумав
  Future<String?> pick(PhotoOrigin origin);
}

class ImagePickerPhotoSource implements PhotoSource {
  ImagePickerPhotoSource([ImagePicker? picker]) : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  @override
  Future<String?> pick(PhotoOrigin origin) async {
    try {
      // системний діалог дозволу на камеру чи фото показує сама ios під час першого виклику.
      // одразу зменшуємо до 1600 px і просимо jpeg — так і heic з галереї стане jpeg
      final file = await _picker.pickImage(
        source: origin == PhotoOrigin.camera ? ImageSource.camera : ImageSource.gallery,
        maxWidth: PhotoProcessing.maxSide.toDouble(),
        maxHeight: PhotoProcessing.maxSide.toDouble(),
        imageQuality: 85,
        requestFullMetadata: false,
      );
      return file?.path;
    } on PlatformException catch (e) {
      throw DataFailure(switch (e.code) {
        'camera_access_denied' => 'Немає доступу до камери. Дозвольте його в Параметрах → Полиця.',
        'photo_access_denied' => 'Немає доступу до фото. Дозвольте його в Параметрах → Полиця.',
        'no_available_camera' => 'Камера на цьому пристрої недоступна.',
        _ => 'Не вдалося отримати фото: ${e.message ?? e.code}',
      });
    }
  }
}

// там, де камери й галереї немає (тести): користувач ніби одразу передумав
class NoPhotoSource implements PhotoSource {
  const NoPhotoSource();

  @override
  Future<String?> pick(PhotoOrigin origin) async => null;
}
