import 'package:flutter_test/flutter_test.dart';
import 'package:my_sweet_chord/theory/chord.dart';
import 'package:my_sweet_chord/theory/key.dart';
import 'package:my_sweet_chord/theory/note.dart';
import 'package:my_sweet_chord/theory/tuning.dart';

String top(Fingering f) => f.identify().first.name;

void main() {
  test('note parsing and spelling', () {
    expect(parseNote('C'), 0);
    expect(parseNote('F#'), 6);
    expect(parseNote('Bb'), 10);
    expect(parseNote('H'), null);
    expect(spell(3, 2), 'Eb');
    expect(spell(9, 6), 'Bbb');
  });

  test('open chords in standard tuning', () {
    const t = Tuning.standard;
    expect(top(const Fingering(tuning: t, frets: [0, 2, 2, 0, 0, 0])), 'Em');
    expect(top(const Fingering(tuning: t, frets: [null, 3, 2, 0, 1, 0])), 'C');
    expect(top(const Fingering(tuning: t, frets: [null, 0, 2, 2, 2, 0])), 'A');
    expect(top(const Fingering(tuning: t, frets: [null, null, 0, 2, 3, 1])), 'Dm');
  });

  test('drop D power chord', () {
    const f = Fingering(tuning: Tuning.dropD, frets: [0, 0, 0, null, null, null]);
    expect(top(f), 'D5');
  });

  test('capo shifts the chord', () {
    // Em shape with capo 2 sounds F#m
    const f = Fingering(tuning: Tuning.standard, capo: 2, frets: [0, 2, 2, 0, 0, 0]);
    expect(top(f), 'F#m');
  });

  test('bass note decides between C6 and Am7/C', () {
    final c6 = identifyChord({0, 4, 7, 9}, bass: 0);
    expect(c6.first.name, 'C6');
    expect(c6.any((m) => m.name == 'Am7/C'), true);
    final am7 = identifyChord({0, 4, 7, 9}, bass: 9);
    expect(am7.first.name, 'Am7');
  });

  test('dim7 spelling', () {
    final m = identifyChord({0, 3, 6, 9}, bass: 0).first;
    expect(m.name, 'Cdim7');
    expect(m.tones.map((t) => t.note).toList(), ['C', 'Eb', 'Gb', 'Bbb']);
  });

  test('extended chord labels', () {
    final m = identifyChord({0, 4, 7, 10, 2}, bass: 0).first; // C9
    expect(m.name, 'C9');
    expect(m.tones.map((t) => t.degree).toList(), ['1', '9', '3', '5', 'b7']);
  });

  test('scale spelling', () {
    expect(spellScale(5, major), ['F', 'G', 'A', 'Bb', 'C', 'D', 'E']);
    expect(spellScale(6, major), ['F#', 'G#', 'A#', 'B', 'C#', 'D#', 'E#']);
    expect(spellScale(9, naturalMinor), ['A', 'B', 'C', 'D', 'E', 'F', 'G']);
  });

  test('C major diatonic chords', () {
    final d = diatonicChords(0, major);
    expect(d.map((c) => c.triadName).toList(), ['C', 'Dm', 'Em', 'F', 'G', 'Am', 'Bdim']);
    expect(d.map((c) => c.roman).toList(), ['I', 'ii', 'iii', 'IV', 'V', 'vi', 'vii°']);
    expect(d.map((c) => c.seventhName).toList(),
        ['Cmaj7', 'Dm7', 'Em7', 'Fmaj7', 'G7', 'Am7', 'Bm7b5']);
  });

  test('roman numerals for borrowed chords', () {
    final bVII = ChordInput.parse('Bb')!;
    expect(romanNumeral(0, bVII.root, bVII.quality), 'bVII');
    final iv = ChordInput.parse('Fm')!;
    expect(romanNumeral(0, iv.root, iv.quality), 'iv');
  });

  test('chord parsing', () {
    expect(ChordInput.parse('F#m7b5')!.name, 'F#m7b5');
    expect(ChordInput.parse('Bbmaj7')!.name, 'Bbmaj7');
    expect(ChordInput.parse('C/E')!.name, 'C');
    expect(ChordInput.parse('C6/9')!.quality.symbol, '6/9');
    expect(ChordInput.parse('Xm'), null);
  });

  test('key finder', () {
    ChordInput c(String s) => ChordInput.parse(s)!;
    final keys = findKeys([c('C'), c('Am'), c('F'), c('G')]);
    expect(keys.first.name, 'C major');
    final minor = findKeys([c('Am'), c('Dm'), c('E7'), c('Am')]);
    expect(minor.first.name, 'A minor');
    expect(minor.first.romans, ['i', 'iv', 'V7', 'i']);
  });
}
