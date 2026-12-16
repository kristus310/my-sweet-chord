import 'package:flutter_test/flutter_test.dart';
import 'package:my_sweet_chord/theory/chord.dart';
import 'package:my_sweet_chord/theory/note.dart';
import 'package:my_sweet_chord/theory/tuning.dart';
import 'package:my_sweet_chord/theory/voicing.dart';

String shape(Voicing v) => v.frets.map((f) => f ?? 'x').join(',');

List<Voicing> all(int root, String symbol, {Tuning tuning = Tuning.standard, int minStrings = 4}) =>
    generateVoicings(
      root: root,
      quality: qualityBySymbol(symbol)!,
      tuning: tuning,
      minStrings: minStrings,
      limit: 5000,
    );

void main() {
  test('open chord shapes are found', () {
    expect(all(0, '').map(shape), contains('x,3,2,0,1,0')); // C
    expect(all(7, '').map(shape), contains('3,2,0,0,0,3')); // G
    expect(all(4, 'm').map(shape), contains('0,2,2,0,0,0')); // Em
    expect(all(2, 'm').map(shape), contains('x,x,0,2,3,1')); // Dm
    expect(all(9, 'm').map(shape), contains('x,0,2,2,1,0')); // Am
  });

  test('F major barre shape is found and marked as a barre', () {
    final f = all(5, '').firstWhere((v) => shape(v) == '1,3,3,2,1,1');
    expect(f.hasBarre, true);
    expect(f.barreFret, 1);
    expect(f.fingers, 4);
  });

  test('best C major voicing is root position', () {
    expect(all(0, '').first.isRootPosition, true);
  });

  test('every voicing of every chord only uses chord tones', () {
    for (final q in chordQualities) {
      final tones = {for (final i in q.intervals) pc(0 + i)};
      for (final v in all(0, q.symbol, minStrings: 3)) {
        expect(v.midi.map(pc).toSet().difference(tones), isEmpty, reason: '${q.symbol} ${shape(v)}');
        final fretted = v.frets.whereType<int>().where((f) => f > 0).toList()..sort();
        if (fretted.isNotEmpty) expect(fretted.last - fretted.first <= 3, true);
        expect(v.fingers <= 4, true);
      }
    }
  });

  test('niche chords have voicings', () {
    expect(all(0, 'dim7').isNotEmpty, true);
    expect(all(0, 'm7b5').isNotEmpty, true);
    expect(all(0, '7#9').isNotEmpty, true);
    expect(all(0, 'maj9').isNotEmpty, true);
  });

  test('tuning and capo change the shapes', () {
    // Drop D: D major with the open D string as bass
    expect(all(2, '', tuning: Tuning.dropD).any((v) => v.frets.first == 0 && v.isRootPosition), true);
    final withCapo = generateVoicings(
      root: 2, // D
      quality: qualityBySymbol('')!,
      capo: 2,
      limit: 5000,
    );
    // Capo 2 on a C shape sounds D
    expect(withCapo.map(shape), contains('x,3,2,0,1,0'));
  });

  test('voicing names include the bass note for inversions', () {
    final inv = all(0, '').firstWhere((v) => !v.isRootPosition && v.bassPc == 4);
    expect(inv.toMatch().name, 'C/E');
  });

  test('root position midi', () {
    expect(rootPositionMidi(0, [0, 4, 7]), [48, 52, 55]);
  });
}
