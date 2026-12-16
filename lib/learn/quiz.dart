import 'dart:math';

import '../theory/chord.dart';
import '../theory/key.dart';
import '../theory/note.dart';
import '../theory/voicing.dart';
import 'explain.dart';

class QuizQuestion {
  final String prompt;
  final List<String> options;
  final int answer;
  final String explanation;

  /// For ear training: notes to strum together, or play one after another.
  final List<int>? chord;
  final List<int>? sequence;

  const QuizQuestion(this.prompt, this.options, this.answer, this.explanation, {this.chord, this.sequence});

  String get correct => options[answer];
  bool get isAudio => chord != null || sequence != null;
}

// (semitones, letter steps, name)
const _intervals = [
  (1, 1, 'minor 2nd'),
  (2, 1, 'major 2nd'),
  (3, 2, 'minor 3rd'),
  (4, 2, 'major 3rd'),
  (5, 3, 'perfect 4th'),
  (6, 4, 'diminished 5th (tritone)'),
  (7, 4, 'perfect 5th'),
  (8, 5, 'minor 6th'),
  (9, 5, 'major 6th'),
  (10, 6, 'minor 7th'),
  (11, 6, 'major 7th'),
];

/// The correctly spelled note [semitones] above a root, e.g. Eb + 4 = G.
String noteAbove(int rootPc, int semitones) {
  final rootName = tonicName(rootPc);
  final iv = _intervals.firstWhere((i) => i.$1 == semitones);
  return spell(pc(rootPc + semitones), letterIndex(rootName) + iv.$2);
}

/// Sharps (positive) or flats (negative) in a major key.
int keySignatureCount(int tonicPc) {
  const table = {0: 0, 7: 1, 2: 2, 9: 3, 4: 4, 11: 5, 6: 6, 1: -5, 8: -4, 3: -3, 10: -2, 5: -1};
  return table[pc(tonicPc)]!;
}

String _sigLabel(int n) {
  if (n == 0) return 'no sharps or flats';
  return n > 0 ? '$n sharp${n == 1 ? '' : 's'}' : '${-n} flat${n == -1 ? '' : 's'}';
}

const _theoryQualities = ['', 'm', '7', 'maj7', 'm7', 'dim', 'sus4', 'sus2', 'add9', 'm7b5', '6', 'aug'];

const _earPools = [
  ['', 'm'],
  ['', 'm', 'dim', 'aug'],
  ['', 'm', 'dim', 'aug', '7', 'maj7', 'm7'],
];
const _earIntervalPools = [
  [3, 4, 7],
  [3, 4, 5, 7, 8, 9],
  [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12],
];

String _cap(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

class QuizGenerator {
  final Random rnd;
  QuizGenerator([Random? random]) : rnd = random ?? Random();

  T _pick<T>(List<T> l) => l[rnd.nextInt(l.length)];

  QuizQuestion _build(
    String prompt,
    String correct,
    Iterable<String> distractors,
    String explanation, {
    List<int>? chord,
    List<int>? sequence,
    int maxOptions = 4,
  }) {
    final pool = <String>[];
    for (final d in distractors) {
      if (d != correct && !pool.contains(d)) pool.add(d);
    }
    pool.shuffle(rnd);
    final options = [correct, ...pool.take(maxOptions - 1)]..shuffle(rnd);
    return QuizQuestion(prompt, options, options.indexOf(correct), explanation, chord: chord, sequence: sequence);
  }

  String _notes(int root, ChordQuality q) => explainChord(root, q).tones.map((t) => t.note).join(' ');
  Set<int> _pcs(int root, ChordQuality q) => {for (final i in q.intervals) pc(root + i)};

  /// "Which notes are in Fm7?"
  QuizQuestion chordTones() {
    final root = rnd.nextInt(12);
    final q = qualityBySymbol(_pick(_theoryQualities))!;
    final name = ChordInput(root, q).name;
    final ex = explainChord(root, q);
    return _build(
      'Which notes are in $name?',
      _notes(root, q),
      [for (final s in _theoryQualities) if (s != q.symbol) _notes(root, qualityBySymbol(s)!)],
      '$name is built from ${ex.formula} on ${ex.match.rootName}: ${ex.tones.map((t) => t.note).join(' ')}.',
    );
  }

  /// "Which chord is spelled C Eb G Bb?"
  QuizQuestion nameChord() {
    final root = rnd.nextInt(12);
    final q = qualityBySymbol(_pick(_theoryQualities))!;
    final name = ChordInput(root, q).name;
    final target = _pcs(root, q);
    final distractors = <String>[];
    for (var i = 0; i < 60; i++) {
      final r2 = rnd.nextBool() ? root : rnd.nextInt(12);
      final q2 = qualityBySymbol(_pick(_theoryQualities))!;
      if (_pcs(r2, q2).length == target.length && _pcs(r2, q2).containsAll(target)) continue; // same notes = also correct
      distractors.add(ChordInput(r2, q2).name);
    }
    final ex = explainChord(root, q);
    return _build(
      'Which chord is spelled  ${ex.tones.map((t) => t.note).join(' ')} ?',
      name,
      distractors,
      '${ex.tones.map((t) => t.note).join(' ')} is ${ex.formula} on ${ex.match.rootName}, which makes $name.',
    );
  }

  (int, bool, List<DiatonicChord>, String) _randomKey() {
    final tonic = rnd.nextInt(12);
    final minor = rnd.nextBool();
    final scale = minor ? naturalMinor : major;
    final name = '${tonicName(tonic, minor: minor)} ${minor ? 'minor' : 'major'}';
    return (tonic, minor, diatonicChords(tonic, scale), name);
  }

  /// "In the key of G major, which chord is the IV?"
  QuizQuestion chordInKey() {
    final (_, _, chords, keyName) = _randomKey();
    final d = rnd.nextInt(7);
    final c = chords[d];
    return _build(
      'In $keyName, which chord is the ${c.roman}?',
      c.triadName,
      [for (final o in chords) o.triadName],
      'The ${c.roman} is built on note ${d + 1} of $keyName, which gives ${c.triadName}.',
    );
  }

  /// "In C major, what Roman numeral is Am?"
  QuizQuestion romanOfChord() {
    final (_, _, chords, keyName) = _randomKey();
    final d = rnd.nextInt(7);
    final c = chords[d];
    return _build(
      'In $keyName, what Roman numeral is ${c.triadName}?',
      c.roman,
      [for (final o in chords) o.roman],
      '${c.triadName} sits on note ${d + 1} of $keyName, so it is ${c.roman}. Capitals are major, lowercase is minor.',
    );
  }

  /// "What note is a major 3rd above Eb?"
  QuizQuestion intervalNote() {
    final root = rnd.nextInt(12);
    final iv = _pick(_intervals);
    final answer = noteAbove(root, iv.$1);
    final rootName = tonicName(root);
    return _build(
      'What note is a ${iv.$3} above $rootName?',
      answer,
      [for (final o in _intervals) noteAbove(root, o.$1)],
      'A ${iv.$3} is ${iv.$1} semitones. $rootName up ${iv.$1} semitones is $answer.',
    );
  }

  /// "How many sharps or flats are in the key of A major?"
  QuizQuestion keySignature() {
    final root = rnd.nextInt(12);
    final n = keySignatureCount(root);
    final name = '${tonicName(root)} major';
    final distractors = <String>[];
    for (final delta in [-2, -1, 1, 2, 3, -3]) {
      final m = n + delta;
      if (m >= -7 && m <= 7) distractors.add(_sigLabel(m));
    }
    return _build(
      'How many sharps or flats does $name have?',
      _sigLabel(n),
      distractors,
      'On the circle of fifths, each step clockwise from C adds a sharp and each step counter-clockwise adds a flat. $name has ${_sigLabel(n)}.',
    );
  }

  /// Ear training: what kind of chord is this? [level] 0 = major/minor, 2 = everything.
  QuizQuestion earChord(int level) {
    final pool = _earPools[level.clamp(0, 2).toInt()];
    final q = qualityBySymbol(_pick(pool))!;
    final root = rnd.nextInt(12);
    return _build(
      'What kind of chord do you hear?',
      _cap(q.name),
      [for (final s in pool) _cap(qualityBySymbol(s)!.name)],
      'That was ${q.name}: ${q.intervals.length} notes with the formula ${explainChord(root, q).formula}.',
      chord: rootPositionMidi(root, q.intervals),
    );
  }

  /// Ear training: which interval is this (two notes, one after the other)?
  QuizQuestion earInterval(int level) {
    final pool = _earIntervalPools[level.clamp(0, 2).toInt()];
    final semis = _pick(pool);
    String nameOf(int s) => s == 12 ? 'octave' : _intervals.firstWhere((i) => i.$1 == s).$3;
    final base = 52 + rnd.nextInt(10);
    return _build(
      'Which interval do you hear?',
      nameOf(semis),
      [for (final s in pool) nameOf(s)],
      'The second note was $semis semitones above the first: a ${nameOf(semis)}.',
      sequence: [base, base + semis],
    );
  }

  QuizQuestion next({bool ear = false, int level = 0}) {
    if (ear) return rnd.nextBool() ? earChord(level) : earInterval(level);
    final gens = [chordTones, nameChord, chordInKey, romanOfChord, intervalNote, keySignature];
    return _pick(gens)();
  }
}
