import 'dart:io';

import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';

import '../../services/photo_processing.dart';
import '../models/models.dart';
import 'data_failure.dart';

// медіафайли: завантаження фото в хмарне сховище і видалення
abstract interface class MediaRepository {
  // фото з пристрою: стискає, робить мініатюру, завантажує в folder і повертає опис файлу
  Future<MediaFile> uploadPhoto(String localPath, {required String folder});

  // видаляє файл разом з мініатюрою; файлу вже немає — не помилка
  Future<void> delete(MediaFile file);
}

// firebase storage: файли лежать як folder/{мітка часу}.jpg і folder/{мітка часу}_thumb.jpg
class FirebaseMediaRepository implements MediaRepository {
  FirebaseMediaRepository(this._storage);

  final FirebaseStorage _storage;

  // однакові файли не змінюються, тож їх можна довго кешувати
  static final _metadata = SettableMetadata(contentType: 'image/jpeg', cacheControl: 'public, max-age=31536000');

  @override
  Future<MediaFile> uploadPhoto(String localPath, {required String folder}) async {
    final PreparedPhoto photo;
    try {
      final bytes = await File(localPath).readAsBytes();
      // декодування і стиснення важкі, тому не в головному isolate, щоб інтерфейс не зависав
      photo = await compute(PhotoProcessing.prepare, bytes);
    } on Object {
      throw const DataFailure('Не вдалося прочитати зображення. Оберіть інше фото.');
    }

    final name = DateTime.now().microsecondsSinceEpoch;
    final main = _storage.ref('$folder/$name.jpg');
    final thumb = _storage.ref('$folder/${name}_thumb.jpg');
    try {
      await main.putData(photo.full, _metadata);
      await thumb.putData(photo.thumb, _metadata);
      return MediaFile(
        path: main.fullPath,
        url: await main.getDownloadURL(),
        thumbPath: thumb.fullPath,
        thumbUrl: await thumb.getDownloadURL(),
        size: photo.full.length,
      );
    } on FirebaseException catch (e) {
      throw DataFailure(_message(e));
    }
  }

  @override
  Future<void> delete(MediaFile file) async {
    for (final path in {file.path, file.thumbPath}) {
      try {
        await _storage.ref(path).delete();
      } on FirebaseException catch (e) {
        if (e.code != 'object-not-found') throw DataFailure(_message(e));
      }
    }
  }

  static String _message(FirebaseException e) => switch (e.code) {
    'unauthorized' || 'unauthenticated' => 'Немає прав на зміну цього фото.',
    'retry-limit-exceeded' || 'canceled' => 'Не вдалося завантажити фото. Перевірте з’єднання.',
    'quota-exceeded' => 'Сховище переповнене, спробуйте пізніше.',
    _ => 'Помилка сховища: ${e.message ?? e.code}',
  };
}

// для тестів і демо: «завантажене» фото — це локальний файл, url вказує на нього ж
class InMemoryMediaRepository implements MediaRepository {
  final uploaded = <MediaFile>[];
  final deleted = <MediaFile>[];

  // щоб перевірити обробку помилок
  DataFailure? failWith;

  @override
  Future<MediaFile> uploadPhoto(String localPath, {required String folder}) async {
    if (failWith != null) throw failWith!;
    final name = '$folder/${uploaded.length + 1}.jpg';
    final file = MediaFile(
      path: name,
      url: localPath,
      thumbPath: name.replaceFirst('.jpg', '_thumb.jpg'),
      thumbUrl: localPath,
      size: 1,
    );
    uploaded.add(file);
    return file;
  }

  @override
  Future<void> delete(MediaFile file) async => deleted.add(file);
}
