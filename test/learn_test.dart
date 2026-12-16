import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:my_sweet_chord/learn/explain.dart';
import 'package:my_sweet_chord/learn/lessons.dart';
import 'package:my_sweet_chord/learn/quiz.dart';
import 'package:my_sweet_chord/theory/chord.dart';

Set<int> pcsOf(String name) => ChordInput.parse(name)!.pitchClasses;

void main() {
  test('every chord quality has an explanation', () {
    for (final q in chordQualities) {
      expect(hasExplanation(q.symbol), true, reason: 'missing text for "${q.symbol}"');
      final ex = explainChord(0, q);
      expect(ex.tones.length, q.intervals.length);
      expect(ex.why.isNotEmpty, true);
    }
  });

  test('Cm7 explained note by note', () {
    final ex = explainChord(0, qualityBySymbol('m7')!);
    expect(ex.tones.map((t) => t.note).toList(), ['C', 'Eb', 'G', 'Bb']);
    expect(ex.tones.map((t) => t.degree).toList(), ['1', 'b3', '5', 'b7']);
    expect(ex.tones.map((t) => t.intervalName).toList(),
        ['root (unison)', 'minor third', 'perfect fifth', 'minor seventh']);
    expect(ex.formula, '1  b3  5  b7');
  });

  test('extensions count as compound intervals', () {
    final ex = explainChord(0, qualityBySymbol('9')!);
    expect(ex.tones.map((t) => t.degree).toList(), ['1', '9', '3', '5', 'b7']);
    expect(ex.tones.map((t) => t.semitones).toList(), [0, 14, 4, 7, 10]);
  });

  test('intervals are spelled correctly', () {
    expect(noteAbove(3, 4), 'G'); // Eb + major 3rd
    expect(noteAbove(6, 4), 'A#'); // F# + major 3rd
    expect(noteAbove(10, 7), 'F'); // Bb + perfect 5th
    expect(noteAbove(0, 6), 'Gb'); // C + tritone, written as a diminished 5th
    expect(noteAbove(4, 10), 'D'); // E + minor 7th
    expect(noteAbove(4, 11), 'D#'); // E + major 7th
  });

  test('key signatures', () {
    expect(keySignatureCount(0), 0);
    expect(keySignatureCount(7), 1);
    expect(keySignatureCount(5), -1);
    expect(keySignatureCount(6), 6);
    expect(keySignatureCount(1), -5);
  });

  void checkWellFormed(QuizQuestion q) {
    expect(q.prompt.isNotEmpty, true);
    expect(q.explanation.isNotEmpty, true);
    expect(q.options.length >= 2 && q.options.length <= 4, true, reason: q.prompt);
    expect(q.options.toSet().length, q.options.length, reason: 'duplicate options: ${q.options}');
    expect(q.answer >= 0 && q.answer < q.options.length, true);
    expect(q.options[q.answer], q.correct);
  }

  test('theory questions are well formed', () {
    final gen = QuizGenerator(Random(1));
    for (var i = 0; i < 600; i++) {
      final q = gen.next();
      checkWellFormed(q);
      expect(q.isAudio, false);
      expect(q.options.length, 4, reason: q.prompt);
    }
  });

  test('ear questions are well formed at every level', () {
    final gen = QuizGenerator(Random(2));
    for (var level = 0; level <= 2; level++) {
      for (var i = 0; i < 200; i++) {
        final q = gen.next(ear: true, level: level);
        checkWellFormed(q);
        expect(q.isAudio, true);
      }
    }
  });

  test('name-the-chord never offers a second correct answer', () {
    final gen = QuizGenerator(Random(3));
    for (var i = 0; i < 400; i++) {
      final q = gen.nameChord();
      final target = pcsOf(q.correct);
      for (final o in q.options) {
        if (o == q.correct) continue;
        final p = pcsOf(o);
        final same = p.length == target.length && p.containsAll(target);
        expect(same, false, reason: '${q.prompt} offered ${q.options}');
      }
    }
  });

  test('lessons have content', () {
    expect(lessons.length, 9);
    for (final l in lessons) {
      expect(l.paragraphs.isNotEmpty, true);
    }
  });
}
