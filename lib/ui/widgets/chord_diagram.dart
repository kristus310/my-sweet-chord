import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Classic vertical chord box: low string on the left, X = muted, O = open.
class ChordDiagram extends StatelessWidget {
  final List<int?> frets;
  final int? barreFret;
  final int barreFrom;
  final int barreTo;
  final double width;
  final double height;

  const ChordDiagram({
    super.key,
    required this.frets,
    this.barreFret,
    this.barreFrom = 0,
    this.barreTo = 0,
    this.width = 120,
    this.height = 140,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final fretted = frets.whereType<int>().where((f) => f > 0).toList();
    var base = 1;
    if (fretted.isNotEmpty && fretted.reduce(math.max) > 5) {
      base = fretted.reduce(math.min);
    }
    return CustomPaint(
      size: Size(width, height),
      painter: _DiagramPainter(
        frets: frets,
        base: base,
        barreFret: barreFret,
        barreFrom: barreFrom,
        barreTo: barreTo,
        line: cs.outline,
        dot: cs.primary,
        onDot: cs.onPrimary,
        text: cs.onSurface,
      ),
    );
  }
}

class _DiagramPainter extends CustomPainter {
  final List<int?> frets;
  final int base;
  final int? barreFret;
  final int barreFrom;
  final int barreTo;
  final Color line;
  final Color dot;
  final Color onDot;
  final Color text;

  _DiagramPainter({
    required this.frets,
    required this.base,
    required this.barreFret,
    required this.barreFrom,
    required this.barreTo,
    required this.line,
    required this.dot,
    required this.onDot,
    required this.text,
  });

  static const int rows = 5;

  void _label(Canvas c, String t, Offset center, Color color, double size) {
    final tp = TextPainter(
      text: TextSpan(text: t, style: TextStyle(color: color, fontSize: size, fontWeight: FontWeight.w600)),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(c, center - Offset(tp.width / 2, tp.height / 2));
  }

  @override
  void paint(Canvas canvas, Size size) {
    final n = frets.length;
    const left = 24.0, top = 24.0, right = 10.0, bottom = 8.0;
    final w = size.width - left - right;
    final h = size.height - top - bottom;
    final dx = w / (n - 1);
    final dy = h / rows;
    double sx(int i) => left + i * dx;

    final thin = Paint()
      ..color = line
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke;
    final thick = Paint()
      ..color = text
      ..strokeWidth = 4
      ..style = PaintingStyle.stroke;

    for (var i = 0; i < n; i++) {
      canvas.drawLine(Offset(sx(i), top), Offset(sx(i), top + h), thin);
    }
    for (var r = 0; r <= rows; r++) {
      final y = top + r * dy;
      canvas.drawLine(Offset(left, y), Offset(left + w, y), (r == 0 && base == 1) ? thick : thin);
    }
    if (base > 1) {
      _label(canvas, '$base', Offset(left - 12, top + dy / 2), text, 12);
    }

    final dotPaint = Paint()..color = dot;
    if (barreFret != null) {
      final row = barreFret! - base;
      if (row >= 0 && row < rows) {
        final y = top + row * dy + dy / 2;
        final bp = Paint()
          ..color = dot
          ..strokeWidth = dy * 0.7
          ..strokeCap = StrokeCap.round;
        canvas.drawLine(Offset(sx(barreFrom), y), Offset(sx(barreTo), y), bp);
      }
    }
    for (var i = 0; i < n; i++) {
      final f = frets[i];
      final x = sx(i);
      if (f == null) {
        final p = Paint()
          ..color = text
          ..strokeWidth = 1.5;
        canvas.drawLine(Offset(x - 4, top - 14), Offset(x + 4, top - 6), p);
        canvas.drawLine(Offset(x + 4, top - 14), Offset(x - 4, top - 6), p);
      } else if (f == 0) {
        canvas.drawCircle(
          Offset(x, top - 10),
          4.5,
          Paint()
            ..color = text
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5,
        );
      } else {
        final row = f - base;
        if (row >= 0 && row < rows) {
          canvas.drawCircle(Offset(x, top + row * dy + dy / 2), dy * 0.36, dotPaint);
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DiagramPainter old) => true;
}
