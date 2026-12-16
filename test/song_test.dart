import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:my_sweet_chord/song/song.dart';
import 'package:my_sweet_chord/song/suggestions.dart';

void main() {
  test('song JSON round trip', () {
    final s = Song.starter()
      ..title = 'Test'
      ..bpm = 87
      ..capo = 2
      ..keyTonic = 0;
    s.sections.first.lyrics = 'la la';
    final copy = Song.fromJson(jsonDecode(jsonEncode(s.toJson())) as Map<String, dynamic>);
    expect(copy.title, 'Test');
    expect(copy.bpm, 87);
    expect(copy.capo, 2);
    expect(copy.keyTonic, 0);
    expect(copy.sections.first.lyrics, 'la la');
    expect(copy.sections.first.chords.map((c) => c.name).toList(), ['C', 'Am', 'F', 'G']);
  });

  test('bad JSON values are clamped, not crashing', () {
    final s = Song.fromJson({'bpm': 9999, 'beatsPerBar': 0, 'sections': [{'chords': [{'root': 14, 'q': 'zzz', 'beats': 0}]}]});
    expect(s.bpm, 300);
    expect(s.beatsPerBar, 1);
    expect(s.sections.first.chords.first.root, 2);
    expect(s.sections.first.chords.first.beats, 1);
    expect(s.sections.first.chords.first.name, 'D'); // unknown quality falls back to major
  });

  test('key is detected automatically, and can be overridden', () {
    final s = Song.starter();
    expect(s.key.name, 'C major');
    expect(s.key.auto, true);
    s.keyTonic = 9;
    s.keyMinor = true;
    expect(s.key.name, 'A minor');
    expect(s.key.auto, false);
  });

  test('transpose moves chords and the chosen key', () {
    final s = Song.starter()..keyTonic = 0;
    s.transpose(2);
    expect(s.sections.first.chords.map((c) => c.name).toList(), ['D', 'Bm', 'G', 'A']);
    expect(s.keyTonic, 2);
    s.transpose(-2);
    expect(s.sections.first.chords.map((c) => c.name).toList(), ['C', 'Am', 'F', 'G']);
  });

  test('ChordPro and plain text export', () {
    final s = Song.starter();
    s.sections.first.lyrics = 'Hello world';
    final cp = s.toChordPro();
    expect(cp, contains('{title: My first song}'));
    expect(cp, contains('[C] [Am] [F] [G]'));
    expect(cp, contains('Hello world'));
    final txt = s.toPlainText();
    expect(txt, contains('Key: C major'));
    expect(txt, contains('C   Am   F   G'));
  });

  test('next-chord suggestions in C major', () {
    final afterG = suggestNext(tonic: 0, minor: false, last: const SongChord(7, '', 4));
    expect(afterG.first.name, 'C');
    expect(afterG.first.roman, 'I');
    expect(afterG.map((n) => n.name), contains('Am')); // deceptive cadence
    final afterC = suggestNext(tonic: 0, minor: false, last: const SongChord(0, '', 4));
    final bVII = afterC.firstWhere((n) => n.roman == 'bVII');
    expect(bVII.name, 'Bb');
    expect(bVII.borrowed, true);
    // chords from the key come before borrowed ones
    expect(afterC.indexOf(bVII) > afterC.indexWhere((n) => !n.borrowed), true);
  });

  test('next-chord suggestions in A minor', () {
    final afterAm = suggestNext(tonic: 9, minor: true, last: const SongChord(9, 'm', 4));
    expect(afterAm.map((n) => n.name), containsAll(['Dm', 'F', 'G']));
  });

  test('suggestions at the start of a section', () {
    final start = suggestNext(tonic: 0, minor: false);
    expect(start.first.name, 'C');
  });

  test('capo helper finds easy shapes', () {
    // Bb F Gm Eb: all awkward barre chords, but capo 3 gives G D Em C
    const chords = [SongChord(10, '', 4), SongChord(5, '', 4), SongChord(7, 'm', 4), SongChord(3, '', 4)];
    final best = suggestCapo(chords).first;
    expect(best.capo, 3);
    expect(best.shapes, ['G', 'D', 'Em', 'C']);
    // Already easy chords need no capo
    const easy = [SongChord(0, '', 4), SongChord(9, 'm', 4), SongChord(5, '', 4), SongChord(7, '', 4)];
    expect(suggestCapo(easy).first.capo, 0);
  });
}
