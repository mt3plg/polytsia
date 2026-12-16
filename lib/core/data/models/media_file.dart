import 'package:equatable/equatable.dart';

// медіафайл зі специфікації лр2: шлях у сховищі, формат, розмір і мініатюра для списків.
// сам файл лежить у firebase storage, а цей опис — у документі firestore (профіль або обладнання)
class MediaFile extends Equatable {
  const MediaFile({
    required this.path,
    required this.url,
    required this.thumbPath,
    required this.thumbUrl,
    required this.size,
    this.contentType = 'image/jpeg',
  });

  // шлях у bucket, типу equipment/{id}/{файл}.jpg — за ним файл видаляють
  final String path;

  // посилання для завантаження (getDownloadURL)
  final String url;

  // зменшена копія для списків і аватарок
  final String thumbPath;
  final String thumbUrl;

  // розмір основного файлу в байтах
  final int size;
  final String contentType;

  Map<String, Object?> toMap() => {
    'path': path,
    'url': url,
    'thumbPath': thumbPath,
    'thumbUrl': thumbUrl,
    'size': size,
    'contentType': contentType,
  };

  // неповний запис (наприклад, з консолі) не валить застосунок — повертаємо null
  static MediaFile? fromMap(Object? raw) {
    if (raw is! Map) return null;
    final path = raw['path'];
    final url = raw['url'];
    if (path is! String || url is! String || url.isEmpty) return null;
    return MediaFile(
      path: path,
      url: url,
      thumbPath: raw['thumbPath'] as String? ?? path,
      thumbUrl: raw['thumbUrl'] as String? ?? url,
      size: (raw['size'] as num?)?.toInt() ?? 0,
      contentType: raw['contentType'] as String? ?? 'image/jpeg',
    );
  }

  @override
  List<Object?> get props => [path, url, thumbPath, thumbUrl, size, contentType];
}
