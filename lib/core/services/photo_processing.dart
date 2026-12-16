import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;

// фото після підготовки: основне і мініатюра, обидва jpeg
class PreparedPhoto {
  const PreparedPhoto({required this.full, required this.thumb, required this.width, required this.height});

  final Uint8List full;
  final Uint8List thumb;
  final int width;
  final int height;
}

// за специфікацією лр2: до 1600 пікселів по довшій стороні, jpeg, окрема мініатюра для списків.
// чиста функція без flutter — запускається в окремому isolate через compute і легко тестується
abstract final class PhotoProcessing {
  static const maxSide = 1600;
  static const thumbSide = 400;

  static PreparedPhoto prepare(Uint8List bytes) {
    final decoded = img.decodeImage(bytes);
    if (decoded == null) throw const FormatException('Не вдалося прочитати зображення');
    // фото з камери часто «лежить на боці» і повернуте лише тегом exif
    final upright = img.bakeOrientation(decoded);
    final full = _fit(upright, maxSide);
    final thumb = _fit(upright, thumbSide);
    return PreparedPhoto(
      full: img.encodeJpg(full, quality: 85),
      thumb: img.encodeJpg(thumb, quality: 80),
      width: full.width,
      height: full.height,
    );
  }

  static img.Image _fit(img.Image src, int side) {
    if (math.max(src.width, src.height) <= side) return src;
    return src.width >= src.height
        ? img.copyResize(src, width: side, interpolation: img.Interpolation.average)
        : img.copyResize(src, height: side, interpolation: img.Interpolation.average);
  }
}
