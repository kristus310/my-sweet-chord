import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theory/borrowed.dart';
import '../theory/chord.dart';
import '../theory/key.dart';
import '../theory/note.dart';
import '../theory/voicing.dart';
import 'audio_helpers.dart';
import 'library_screen.dart';

const _majorPcs = [0, 7, 2, 9, 4, 11, 6, 1, 8, 3, 10, 5];
const _minorPcs = [9, 4, 11, 6, 1, 8, 3, 10, 5, 0, 7, 2];
const _majorNames = ['C', 'G', 'D', 'A', 'E', 'B', 'F#', 'Db', 'Ab', 'Eb', 'Bb', 'F'];
const _minorNames = ['Am', 'Em', 'Bm', 'F#m', 'C#m', 'G#m', 'Ebm', 'Bbm', 'Fm', 'Cm', 'Gm', 'Dm'];

/// Interactive circle of fifths. Tap a key: its diatonic chords light up
/// (IV, I, V outside; ii, vi, iii inside), and borrowed / secondary-dominant
/// chords for that key are listed below.
class CircleScreen extends StatefulWidget {
  const CircleScreen({super.key});

  @override
  State<CircleScreen> createState() => _CircleScreenState();
}

class _CircleScreenState extends State<CircleScreen> {
  int _tonic = 0;
  bool _minor = false;

  int get _selIndex => (_minor ? _minorPcs : _majorPcs).indexOf(_tonic);

  void _tap(Offset pos, double side) {
    final v = pos - Offset(side / 2, side / 2);
    final r = v.distance / (side / 2);
    if (r > 1 || r < 0.3) return;
    var a = math.atan2(v.dy, v.dx) + math.pi / 2 + math.pi / 12;
    a = a % (2 * math.pi);
    final idx = (a / (math.pi / 6)).floor() % 12;
    final outer = r >= 0.64;
    setState(() {
      _minor = !outer;
      _tonic = outer ? _majorPcs[idx] : _minorPcs[idx];
    });
  }

  void _openLibrary(int root, String symbol) {
    final q = qualityBySymbol(symbol);
    if (q == null) return;
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => LibraryScreen(initialRoot: root, initialQuality: q),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final scale = _minor ? naturalMinor : major;
    final keyName = '${tonicName(_tonic, minor: _minor)} ${_minor ? 'minor' : 'major'}';
    final relTonic = _minor ? pc(_tonic + 3) : pc(_tonic + 9);
    final relName = '${tonicName(relTonic, minor: !_minor)} ${_minor ? 'major' : 'minor'}';
    final diatonic = diatonicChords(_tonic, scale);
    final color = colorChords(_tonic, _minor);
    final groups = <String>[];
    for (final c in color) {
      if (!groups.contains(c.group)) groups.add(c.group);
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        LayoutBuilder(builder: (context, cons) {
          final side = math.min(cons.maxWidth, 400.0);
          return Center(
            child: SizedBox(
              width: side,
              height: side,
              child: GestureDetector(
                onTapUp: (d) => _tap(d.localPosition, side),
                child: CustomPaint(painter: _CirclePainter(_selIndex, _minor, cs)),
              ),
            ),
          );
        }),
        const SizedBox(height: 12),
        Text(keyName, style: tt.headlineSmall),
        Text('Tap the circle to pick a key. Outer ring: major keys. Inner ring: their relative minors.', style: tt.bodySmall),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 4, children: [
          ActionChip(
            label: Text('Relative: $relName'),
            onPressed: () => setState(() {
              _tonic = relTonic;
              _minor = !_minor;
            }),
          ),
          ActionChip(
            label: Text('V: ${tonicName(pc(_tonic + 7), minor: _minor)}${_minor ? 'm' : ''} (clockwise)'),
            onPressed: () => setState(() => _tonic = pc(_tonic + 7)),
          ),
          ActionChip(
            label: Text('IV: ${tonicName(pc(_tonic + 5), minor: _minor)}${_minor ? 'm' : ''} (counter-clockwise)'),
            onPressed: () => setState(() => _tonic = pc(_tonic + 5)),
          ),
        ]),
        const Divider(height: 28),
        Text('Chords in $keyName', style: tt.titleMedium),
        const SizedBox(height: 6),
        Wrap(spacing: 8, runSpacing: 4, children: [
          for (final c in diatonic)
            ActionChip(
              label: Text('${c.triadName}  ${c.roman}'),
              onPressed: c.triad == null ? null : () => playMidi(context, rootPositionMidi(c.root, c.triad!.intervals)),
            ),
        ]),
        const SizedBox(height: 6),
        Text('Tap a chip to hear it.', style: tt.bodySmall),
        for (final g in groups) ...[
          const Divider(height: 28),
          Text(g, style: tt.titleMedium),
          for (final c in color.where((c) => c.group == g))
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: SizedBox(
                width: 100,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: ActionChip(
                    label: Text(c.name),
                    onPressed: () => playMidi(context, rootPositionMidi(c.root, c.quality.intervals)),
                  ),
                ),
              ),
              title: Text(c.roman),
              subtitle: Text(c.why),
              trailing: IconButton(
                icon: const Icon(Icons.library_music),
                tooltip: 'See voicings',
                onPressed: () => _openLibrary(c.root, c.symbol),
              ),
            ),
        ],
      ],
    );
  }
}

class _CirclePainter extends CustomPainter {
  final int sel;
  final bool minor;
  final ColorScheme cs;
  _CirclePainter(this.sel, this.minor, this.cs);

  Path _segment(Offset c, double r1, double r2, double a0, double sweep) {
    return Path()
      ..arcTo(Rect.fromCircle(center: c, radius: r2), a0, sweep, true)
      ..arcTo(Rect.fromCircle(center: c, radius: r1), a0 + sweep, -sweep, false)
      ..close();
  }

  void _label(Canvas canvas, String t, Offset center, Color color, double size, bool bold) {
    final tp = TextPainter(
      text: TextSpan(text: t, style: TextStyle(color: color, fontSize: size, fontWeight: bold ? FontWeight.bold : FontWeight.w500)),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2));
  }

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final R = size.width / 2;
    final border = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..color = cs.surface;

    for (final inner in [false, true]) {
      final r1 = inner ? 0.32 * R : 0.66 * R;
      final r2 = inner ? 0.62 * R : 0.98 * R;
      final labelR = (r1 + r2) / 2;
      for (var i = 0; i < 12; i++) {
        final mid = -math.pi / 2 + i * math.pi / 6;
        final path = _segment(c, r1, r2, mid - math.pi / 12, math.pi / 6);
        final sameRing = inner == minor;
        final inKey = sel >= 0 && (i == sel || i == (sel + 1) % 12 || i == (sel + 11) % 12);
        Color bg = inner ? cs.surfaceContainerHigh : cs.surfaceContainerHighest;
        Color fg = cs.onSurface;
        if (inKey && sameRing && i == sel) {
          bg = cs.primary;
          fg = cs.onPrimary;
        } else if (inKey && sameRing) {
          bg = cs.primaryContainer;
          fg = cs.onPrimaryContainer;
        } else if (inKey) {
          bg = cs.secondaryContainer;
          fg = cs.onSecondaryContainer;
        }
        canvas.drawPath(path, Paint()..color = bg);
        canvas.drawPath(path, border);
        _label(
          canvas,
          inner ? _minorNames[i] : _majorNames[i],
          c + Offset(math.cos(mid), math.sin(mid)) * labelR,
          fg,
          inner ? R * 0.075 : R * 0.095,
          inKey && sameRing && i == sel,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _CirclePainter old) => old.sel != sel || old.minor != minor || old.cs != cs;
}
