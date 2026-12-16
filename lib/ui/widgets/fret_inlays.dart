import 'package:material_ui/material_ui.dart';

const _singleInlays = {3, 5, 7, 9, 15, 17, 19, 21};
const _doubleInlays = {12, 24};

/// The little position dots of a real fretboard: single dots at frets
/// 3, 5, 7, 9, 15, 17, 19, 21 and double dots at 12 and 24. Purely visual.
///
/// [firstFretX] is the left edge of the cell for [firstFret]; [top] is where the
/// first string row starts. Put these in a Stack BEHIND the string rows.
List<Widget> fretInlays({
  required int firstFret,
  required int fretCount,
  required int stringCount,
  required double firstFretX,
  required double cellW,
  required double top,
  required double cellH,
  required Color color,
}) {
  final out = <Widget>[];
  final mid = stringCount / 2; // the gap between the two middle strings
  final r = (cellW * 0.22).clamp(3.0, 6.0).toDouble();

  Widget dot(double cx, double cy) => Positioned(
        left: cx - r,
        top: cy - r,
        child: IgnorePointer(
          child: Container(
            width: r * 2,
            height: r * 2,
            decoration: BoxDecoration(shape: BoxShape.circle, color: color),
          ),
        ),
      );

  for (var f = firstFret; f <= fretCount; f++) {
    final cx = firstFretX + (f - firstFret) * cellW + cellW / 2;
    if (_singleInlays.contains(f)) {
      out.add(dot(cx, top + mid * cellH));
    } else if (_doubleInlays.contains(f)) {
      out.add(dot(cx, top + (mid - 1) * cellH));
      out.add(dot(cx, top + (mid + 1) * cellH));
    }
  }
  return out;
}
