import 'package:material_ui/material_ui.dart';

import '../data/models/models.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

// шкала зайнятості дня 08:00–20:00: зайняте заштриховано, обраний інтервал помаранчевий
class OccupancyBar extends StatelessWidget {
  const OccupancyBar({
    super.key,
    required this.day,
    required this.busy,
    this.selection,
    this.height = 40,
    this.showScale = true,
  });

  static const fromHour = 8;
  static const toHour = 20;

  final DateTime day;
  final List<Booking> busy;
  final (DateTime, DateTime)? selection;
  final double height;
  final bool showScale;

  @override
  Widget build(BuildContext context) {
    final bar = Semantics(
      label: 'Зайнятість на день: ${busy.length} бронювань',
      child: CustomPaint(
        size: Size.fromHeight(height),
        painter: _OccupancyPainter(day: day, busy: [for (final b in busy) (b.start, b.end)], selection: selection),
      ),
    );
    if (!showScale) return bar;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        bar,
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            for (var h = fromHour; h <= toHour; h += 3)
              Text('${h.toString().padLeft(2, '0')}:00', style: AppTextStyles.mono(size: 11, color: AppColors.ink2)),
          ],
        ),
      ],
    );
  }
}

class _OccupancyPainter extends CustomPainter {
  _OccupancyPainter({required this.day, required this.busy, required this.selection});

  final DateTime day;
  final List<(DateTime, DateTime)> busy;
  final (DateTime, DateTime)? selection;

  DateTime get _from => DateTime(day.year, day.month, day.day, OccupancyBar.fromHour);
  DateTime get _to => DateTime(day.year, day.month, day.day, OccupancyBar.toHour);

  // частка дня від 0 до 1, з обрізанням по краях
  double _x(DateTime t, double width) {
    final total = _to.difference(_from).inMinutes;
    final m = t.difference(_from).inMinutes.clamp(0, total);
    return width * m / total;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final r = Radius.circular(size.height / 2.6);
    final outer = RRect.fromRectAndRadius(Offset.zero & size, r);
    canvas.drawRRect(outer, Paint()..color = AppColors.surface);
    canvas.drawRRect(
      outer,
      Paint()
        ..style = PaintingStyle.stroke
        ..color = AppColors.line
        ..strokeWidth = 1.2,
    );
    const pad = 5.0;
    final inner = Rect.fromLTWH(pad, pad, size.width - pad * 2, size.height - pad * 2);

    for (final (s, e) in busy) {
      if (!e.isAfter(_from) || !s.isBefore(_to)) continue;
      final left = inner.left + _x(s, inner.width), right = inner.left + _x(e, inner.width);
      if (right - left < 1) continue;
      final rect = RRect.fromLTRBR(left, inner.top, right, inner.bottom, Radius.circular(inner.height / 2.6));
      canvas.drawRRect(rect, Paint()..color = AppColors.stone);
      canvas.save();
      canvas.clipRRect(rect);
      final hatch = Paint()
        ..color = AppColors.ink3
        ..strokeWidth = 1.3;
      for (var x = left - inner.height; x < right; x += 7) {
        canvas.drawLine(Offset(x, inner.bottom), Offset(x + inner.height, inner.top), hatch);
      }
      canvas.restore();
    }

    final sel = selection;
    if (sel != null && sel.$2.isAfter(_from) && sel.$1.isBefore(_to)) {
      final left = inner.left + _x(sel.$1, inner.width), right = inner.left + _x(sel.$2, inner.width);
      canvas.drawRRect(
        RRect.fromLTRBR(left, inner.top, right, inner.bottom, const Radius.circular(6)),
        Paint()..color = AppColors.accent,
      );
      final handle = Paint()
        ..color = AppColors.ink
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round;
      for (final x in [left, right]) {
        canvas.drawLine(Offset(x, 2), Offset(x, size.height - 2), handle);
      }
    }
  }

  @override
  bool shouldRepaint(_OccupancyPainter old) => old.day != day || old.busy != busy || old.selection != selection;
}
