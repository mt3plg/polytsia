import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';

// штрихкод просто для краси
class Barcode extends StatelessWidget {
  const Barcode({super.key, this.width = 120, this.height = 36, this.color = Colors.black, this.seed = 3});

  final double width;
  final double height;
  final Color color;
  final int seed;

  @override
  Widget build(BuildContext context) => CustomPaint(size: Size(width, height), painter: _BarcodePainter(color, seed));
}

class _BarcodePainter extends CustomPainter {
  _BarcodePainter(this.color, this.seed);

  final Color color;
  final int seed;
  static const _pattern = [2, 1, 1, 3, 1, 2, 1, 1, 2, 3, 1, 1, 2, 1, 3, 1, 2, 2, 1, 1, 3, 1, 1, 2];

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    var x = 0.0;
    var i = 0;
    while (x < size.width) {
      final w = _pattern[(i + seed) % _pattern.length] * 0.9;
      if (i.isEven) canvas.drawRect(Rect.fromLTWH(x, 0, w, size.height), paint);
      x += w + 1.1;
      i++;
    }
  }

  @override
  bool shouldRepaint(_BarcodePainter old) => old.color != color || old.seed != seed;
}

// qr-код бронювання (фв-8): лаборант сканує його під час видачі (фв-13).
// без data — декоративний знак, як у макеті, для місць, де код не потрібен
class QrCodeMark extends StatelessWidget {
  const QrCodeMark({super.key, this.size = 56, this.data});

  final double size;
  final String? data;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    padding: EdgeInsets.all(size > 100 ? 10 : 4),
    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(size > 100 ? 16 : 6)),
    child: data == null
        ? const CustomPaint(painter: _QrPainter())
        : QrImageView(
            data: data!,
            padding: EdgeInsets.zero,
            backgroundColor: Colors.white,
            eyeStyle: const QrEyeStyle(eyeShape: QrEyeShape.square, color: Colors.black),
            dataModuleStyle: const QrDataModuleStyle(dataModuleShape: QrDataModuleShape.square, color: Colors.black),
          ),
  );
}

class _QrPainter extends CustomPainter {
  const _QrPainter();

  static const _n = 17;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.width / _n;
    final ink = Paint()..color = Colors.black;
    final white = Paint()..color = Colors.white;
    const finders = [(0, 0), (0, _n - 7), (_n - 7, 0)];
    bool inFinder(int i, int j) => finders.any((f) => i >= f.$1 - 1 && i <= f.$1 + 7 && j >= f.$2 - 1 && j <= f.$2 + 7);
    for (var i = 0; i < _n; i++) {
      for (var j = 0; j < _n; j++) {
        if (inFinder(i, j)) continue;
        final h = ((i * 7919 + j * 104729 + i * j * 31) * 2654435761 >> 7) % 100;
        if (h < 46) canvas.drawRect(Rect.fromLTWH(j * c, i * c, c + 0.2, c + 0.2), ink);
      }
    }
    for (final (fi, fj) in finders) {
      canvas.drawRect(Rect.fromLTWH(fj * c, fi * c, 7 * c, 7 * c), ink);
      canvas.drawRect(Rect.fromLTWH((fj + 1) * c, (fi + 1) * c, 5 * c, 5 * c), white);
      canvas.drawRect(Rect.fromLTWH((fj + 2) * c, (fi + 2) * c, 3 * c, 3 * c), ink);
    }
  }

  @override
  bool shouldRepaint(_QrPainter old) => false;
}
