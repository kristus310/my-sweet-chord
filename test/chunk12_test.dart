import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:my_sweet_chord/theory/chord.dart';
import 'package:my_sweet_chord/theory/chord_text.dart';
import 'package:my_sweet_chord/ui/widgets/fret_inlays.dart';

void main() {
  test('copied chord names drop the (no5)/(no root) notes', () {
    expect(plainChordName('G6(no5)/E'), 'G6/E');
    expect(plainChordName('C9(no root)'), 'C9');
    expect(plainChordName('Cmaj7'), 'Cmaj7');
    expect(plainChordName('Cm6/9'), 'Cm6/9');
    expect(plainChordName('Cdim7/Bbb'), 'Cdim7/A');
  });

  test('every name the identifier can produce can be pasted back in', () {
    for (final q in chordQualities) {
      final pcs = {for (final i in q.intervals) i % 12};
      for (final bass in [0, if (pcs.length > 1) q.intervals[1] % 12]) {
        for (final m in identifyChord(pcs, bass: bass)) {
          final plain = plainChordName(m.name);
          expect(ChordInput.parse(plain), isNotNull, reason: '"${m.name}" became "$plain"');
        }
      }
    }
  });

  test('chord lists are read from pasted text', () {
    final r = parseChordList('Am, F  C|G x# Bb7\nDm7b5');
    expect(r.chords.map((c) => c.name).toList(), ['Am', 'F', 'C', 'G', 'Bb7', 'Dm7b5']);
    expect(r.unrecognised, ['x#']);
    expect(parseChordList('   ').chords, isEmpty);
  });

  test('fretboard inlay dots: single and double markers', () {
    const c = Color(0xFF000000);
    int count(int first, int frets) => fretInlays(
          firstFret: first,
          fretCount: frets,
          stringCount: 6,
          firstFretX: 28,
          cellW: 30,
          top: 18,
          cellH: 40,
          color: c,
        ).length;
    expect(count(1, 12), 6); // single dots at 3, 5, 7, 9 and a double dot at 12
    expect(count(0, 12), 6);
    expect(count(1, 15), 7); // plus a single dot at 15
    expect(count(1, 24), 12); // singles 3,5,7,9,15,17,19,21 and doubles at 12 and 24
  });
}
