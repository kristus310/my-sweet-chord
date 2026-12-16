import 'package:flutter_test/flutter_test.dart';
import 'package:my_sweet_chord/song/pdf_export.dart';
import 'package:my_sweet_chord/song/song.dart';
import 'package:my_sweet_chord/theory/caged.dart';
import 'package:my_sweet_chord/theory/note.dart';
import 'package:my_sweet_chord/theory/voicing.dart';

void main() {
  test('CAGED shapes for C major, in order up the neck', () {
    expect(cagedPlacements(0, fretCount: 12).map((p) => p.shape).toList(), ['C', 'A', 'G', 'E']);
    expect(cagedPlacements(0, fretCount: 15).map((p) => p.shape).toList(), ['C', 'A', 'G', 'E', 'D', 'C']);
    final a = cagedPlacements(0, fretCount: 12)[1];
    expect(a.frets, [null, 3, 5, 5, 5, 3]); // A shape at the 3rd fret = C major
    final d = cagedPlacements(0, fretCount: 15).firstWhere((p) => p.shape == 'D');
    expect(d.frets, [null, null, 10, 12, 13, 12]);
  });

  test('every CAGED shape, in every key, is a real major chord', () {
    for (var root = 0; root < 12; root++) {
      final chord = {root, pc(root + 4), pc(root + 7)};
      final placements = cagedPlacements(root, fretCount: 24);
      expect(placements.map((p) => p.shape).toSet(), {'C', 'A', 'G', 'E', 'D'}, reason: 'root $root');
      var lastMin = -1;
      for (final p in placements) {
        expect(p.frets.length, 6);
        final pcs = p.midi.map(pc).toSet();
        expect(chord.containsAll(pcs), true, reason: '${p.shape} shape for root $root: ${p.frets}');
        expect(pcs.contains(root), true);
        expect(p.minFret >= lastMin, true, reason: 'not sorted');
        lastMin = p.minFret;
        expect(p.frets.whereType<int>().every((f) => f >= 0 && f <= 24), true);
      }
    }
  });

  test('shape analysis finds the barre in an F major E-shape', () {
    final f = analyzeShape([1, 3, 3, 2, 1, 1])!;
    expect(f.barreFret, 1);
    expect(f.fingers, 4);
    final open = analyzeShape([null, 3, 2, 0, 1, 0])!;
    expect(open.barreFret, null);
    expect(open.fingers, 3);
  });

  test('PDF with chord diagrams is produced, including a capo song', () async {
    final song = Song.starter();
    song.sections.first.chords.add(const SongChord(10, '7', 4));
    final plain = await songToPdf(song);
    expect(String.fromCharCodes(plain.sublist(0, 5)), '%PDF-');
    song.capo = 3;
    final withCapo = await songToPdf(song);
    expect(String.fromCharCodes(withCapo.sublist(0, 5)), '%PDF-');
    expect(plain.length > 1000, true);
  });
}
