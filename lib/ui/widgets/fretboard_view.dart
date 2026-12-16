import 'package:material_ui/material_ui.dart';

import '../../theory/note.dart';
import '../../theory/tuning.dart';
import 'fret_inlays.dart';

/// Read-only fretboard that marks every position of the notes in [labels]
/// (pitch class -> text to show). The note matching [rootPc] is highlighted.
/// Frets are sized to fit the screen width; it only scrolls if there are many.
class FretboardView extends StatelessWidget {
  final Tuning tuning;
  final Map<int, String> labels;
  final int rootPc;
  final int fretCount;
  final void Function(int midi)? onNote;

  /// Optional coloured dots: key = string * 100 + fret. With [dimScale], the
  /// other scale notes are drawn small and faint behind them.
  final Map<int, Color>? marks;
  final bool dimScale;

  const FretboardView({
    super.key,
    required this.tuning,
    required this.labels,
    required this.rootPc,
    this.fretCount = 12,
    this.onNote,
    this.marks,
    this.dimScale = false,
  });

  static const double cellH = 38;
  static const double labelW = 28;
  static const _markers = {3, 5, 7, 9, 12, 15, 17, 19, 21, 24};

  static const double headerH = 18;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return LayoutBuilder(builder: (context, cons) {
      final avail = cons.maxWidth.isFinite ? cons.maxWidth : 600.0;
      final cellW = ((avail - labelW) / (fretCount + 1)).clamp(24.0, 46.0).toDouble();
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Stack(children: [
          ...fretInlays(
            firstFret: 0,
            fretCount: fretCount,
            stringCount: tuning.midi.length,
            firstFretX: labelW,
            cellW: cellW,
            top: headerH,
            cellH: cellH,
            color: cs.onSurface.withValues(alpha: 0.28),
          ),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(
              height: headerH,
              child: Row(children: [
                const SizedBox(width: labelW),
                for (var f = 0; f <= fretCount; f++)
                  SizedBox(
                    width: cellW,
                    child: Center(
                      child: Text(
                        f == 0 ? '' : '$f',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: _markers.contains(f) ? FontWeight.bold : FontWeight.normal,
                          color: _markers.contains(f) ? cs.primary : cs.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
              ]),
            ),
            for (var s = tuning.midi.length - 1; s >= 0; s--)
              Row(children: [
                SizedBox(
                  width: labelW,
                  child: Center(child: Text(sharpName(tuning.midi[s]), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
                ),
                for (var f = 0; f <= fretCount; f++) _cell(cs, cellW, s, f),
              ]),
          ]),
        ]),
      );
    });
  }

  Widget _cell(ColorScheme cs, double cellW, int s, int f) {
    final midi = tuning.midi[s] + f;
    final p = pc(midi);
    final label = labels[p];
    final isRoot = p == rootPc;
    final markColor = marks?[s * 100 + f];
    final dot = (cellW - 4).clamp(18.0, 28.0).toDouble();
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: label == null || onNote == null ? null : () => onNote!(midi),
      child: SizedBox(
        width: cellW,
        height: cellH,
        child: Stack(alignment: Alignment.center, children: [
          Container(height: 1.5, color: cs.outline),
          Align(
            alignment: Alignment.centerRight,
            child: Container(width: f == 0 ? 4 : 2, color: f == 0 ? cs.onSurface : cs.outlineVariant),
          ),
          if (markColor != null)
            Container(
              width: dot,
              height: dot,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: markColor,
                border: isRoot ? Border.all(color: Colors.white, width: 2.5) : null,
              ),
              child: Text(
                label ?? sharpName(p),
                style: TextStyle(fontSize: dot < 24 ? 9 : 12, fontWeight: FontWeight.bold, color: Colors.white),
              ),
            )
          else if (label != null && dimScale)
            Container(
              width: dot * 0.45,
              height: dot * 0.45,
              decoration: BoxDecoration(shape: BoxShape.circle, color: cs.outlineVariant),
            )
          else if (label != null)
            Container(
              width: dot,
              height: dot,
              alignment: Alignment.center,
              decoration: BoxDecoration(shape: BoxShape.circle, color: isRoot ? cs.primary : cs.secondaryContainer),
              child: Text(
                label,
                style: TextStyle(
                  fontSize: label.length > 2 || dot < 24 ? 9 : 12,
                  fontWeight: FontWeight.bold,
                  color: isRoot ? cs.onPrimary : cs.onSecondaryContainer,
                ),
              ),
            ),
        ]),
      ),
    );
  }
}
