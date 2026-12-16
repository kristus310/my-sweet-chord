import 'chord.dart';
import 'note.dart';

class ScaleType {
  final String name;
  final List<int> intervals;
  const ScaleType(this.name, this.intervals);
  bool get isMinorish => intervals.contains(3);
}

const major = ScaleType('Major', [0, 2, 4, 5, 7, 9, 11]);
const naturalMinor = ScaleType('Natural minor', [0, 2, 3, 5, 7, 8, 10]);
const harmonicMinor = ScaleType('Harmonic minor', [0, 2, 3, 5, 7, 8, 11]);
const melodicMinor = ScaleType('Melodic minor', [0, 2, 3, 5, 7, 9, 11]);
const dorian = ScaleType('Dorian', [0, 2, 3, 5, 7, 9, 10]);
const phrygian = ScaleType('Phrygian', [0, 1, 3, 5, 7, 8, 10]);
const lydian = ScaleType('Lydian', [0, 2, 4, 6, 7, 9, 11]);
const mixolydian = ScaleType('Mixolydian', [0, 2, 4, 5, 7, 9, 10]);
const locrian = ScaleType('Locrian', [0, 1, 3, 5, 6, 8, 10]);
const majorPentatonic = ScaleType('Major pentatonic', [0, 2, 4, 7, 9]);
const minorPentatonic = ScaleType('Minor pentatonic', [0, 3, 5, 7, 10]);
const bluesScale = ScaleType('Blues', [0, 3, 5, 6, 7, 10]);

const allScales = [
  major, naturalMinor, harmonicMinor, melodicMinor, dorian, phrygian, lydian,
  mixolydian, locrian, majorPentatonic, minorPentatonic, bluesScale,
];

/// Note names of a scale. Seven-note scales get proper letter spelling
/// (F major has Bb, not A#).
List<String> spellScale(int tonic, ScaleType scale) {
  final t = tonicName(tonic, minor: scale.isMinorish);
  if (scale.intervals.length == 7) {
    final start = letterIndex(t);
    return [for (var i = 0; i < 7; i++) spell(tonic + scale.intervals[i], start + i)];
  }
  final useFlats = t.contains('b');
  return [for (final i in scale.intervals) useFlats ? flatName(tonic + i) : sharpName(tonic + i)];
}

const _numerals = ['I', 'II', 'III', 'IV', 'V', 'VI', 'VII'];
const _chromaticNumerals = [
  'I', 'bII', 'II', 'bIII', 'III', 'IV', 'bV', 'V', 'bVI', 'VI', 'bVII', 'VII'
];

String _romanSuffix(ChordQuality q) {
  final s = q.symbol;
  if (s == '' || s == 'm') return '';
  if (s == 'dim') return '°';
  if (s == 'dim7') return '°7';
  if (s == 'm7b5') return 'ø7';
  if (q.isMinorish && s.startsWith('m') && !s.startsWith('maj')) return s.substring(1);
  return s;
}

/// Roman numeral of any chord relative to a tonic: C in key of G -> "IV",
/// Eb in key of C -> "bIII". Works for borrowed/chromatic chords too.
String romanNumeral(int tonic, int root, ChordQuality q) {
  final base = _chromaticNumerals[pc(root - tonic)];
  return '${q.isMinorish ? base.toLowerCase() : base}${_romanSuffix(q)}';
}

class DiatonicChord {
  final int degree; // 1..7
  final int root;
  final String rootName;
  final ChordQuality? triad;
  final ChordQuality? seventh;
  final String roman;
  final String romanSeventh;
  const DiatonicChord(this.degree, this.root, this.rootName, this.triad, this.seventh,
      this.roman, this.romanSeventh);

  String get triadName => '$rootName${triad?.symbol ?? '?'}';
  String get seventhName => '$rootName${seventh?.symbol ?? '?'}';
}

/// Triads and 7th chords built by stacking thirds on each degree of a
/// seven-note scale.
List<DiatonicChord> diatonicChords(int tonic, ScaleType scale) {
  assert(scale.intervals.length == 7);
  final pcs = [for (final i in scale.intervals) pc(tonic + i)];
  final names = spellScale(tonic, scale);
  return [
    for (var i = 0; i < 7; i++)
      () {
        final r = pcs[i];
        final triadSet = {0, pc(pcs[(i + 2) % 7] - r), pc(pcs[(i + 4) % 7] - r)};
        final seventhSet = {...triadSet, pc(pcs[(i + 6) % 7] - r)};
        final triad = qualityForIntervals(triadSet);
        final seventh = qualityForIntervals(seventhSet);
        final base = _numerals[i];
        final lower = triad != null && triad.isMinorish;
        final suffix = triad == null
            ? ''
            : (triad.symbol == 'dim' ? '°' : (triad.symbol == 'aug' ? '+' : ''));
        final r7 = seventh == null
            ? ''
            : '${seventh.isMinorish ? base.toLowerCase() : base}${_romanSuffix(seventh)}';
        return DiatonicChord(i + 1, r, names[i], triad, seventh,
            '${lower ? base.toLowerCase() : base}$suffix', r7);
      }()
  ];
}

class KeyMatch {
  final int tonic;
  final bool minor;
  final double score;
  final List<String> romans;
  final List<bool> inKey;

  /// Set for modes and harmonic/melodic minor; null for plain major/minor.
  final ScaleType? scale;
  const KeyMatch(this.tonic, this.minor, this.score, this.romans, this.inKey, {this.scale});

  String get name => scale == null
      ? '${tonicName(tonic, minor: minor)} ${minor ? 'minor' : 'major'}'
      : '${tonicName(tonic, minor: minor)} ${scale!.name.toLowerCase()}';
}

const _modeCandidates = [dorian, phrygian, lydian, mixolydian, locrian, harmonicMinor, melodicMinor];

/// Ranks keys by how well they explain the chords. Ambiguous sets
/// (C major vs A minor) are separated by tonic evidence: first/last chord and
/// the presence of the dominant (V) chord. With [includeModes], dorian,
/// phrygian, lydian, mixolydian, locrian, harmonic and melodic minor are
/// ranked too (with a penalty so plain major/minor win ties; harmonic and
/// melodic minor only win when the chords clearly need them).
List<KeyMatch> findKeys(List<ChordInput> chords, {bool includeModes = false}) {
  if (chords.isEmpty) return [];
  final results = <KeyMatch>[];
  final allTones = <int>{for (final c in chords) ...c.pitchClasses};
  final candidates = <(ScaleType, bool)>[
    (major, false),
    (naturalMinor, false),
    if (includeModes) for (final s in _modeCandidates) (s, true),
  ];
  for (final (scale, isMode) in candidates) {
    final tonicMinor = !scale.intervals.contains(4);
    for (var tonic = 0; tonic < 12; tonic++) {
      final natural = {for (final i in scale.intervals) pc(tonic + i)};
      final union = {...natural, if (scale == naturalMinor) pc(tonic + 11)}; // harmonic leading tone
      var score = 0.0;
      final inKey = <bool>[];
      for (final c in chords) {
        final cp = c.pitchClasses;
        if (natural.containsAll(cp)) {
          score += 10;
          inKey.add(true);
        } else if (union.containsAll(cp)) {
          score += 8;
          inKey.add(true);
        } else {
          inKey.add(false);
        }
      }
      score += 2 * allTones.where(natural.contains).length / allTones.length;

      bool isTonic(ChordInput c) =>
          c.root == tonic &&
          c.quality.intervals.contains(7) &&
          (tonicMinor ? c.quality.isMinorish : c.quality.intervals.contains(4));
      if (isTonic(chords.first)) score += 4;
      if (chords.length > 1 && isTonic(chords.last)) score += 3;
      final hasDominant = chords.any((c) =>
          c.root == pc(tonic + 7) &&
          c.quality.intervals.contains(4) &&
          c.quality.intervals.contains(7));
      if (hasDominant) score += 2;
      if (isMode) score -= (scale == harmonicMinor || scale == melodicMinor) ? 4.0 : 1.5;

      results.add(KeyMatch(
        tonic,
        tonicMinor,
        score,
        [for (final c in chords) romanNumeral(tonic, c.root, c.quality)],
        inKey,
        scale: isMode ? scale : null,
      ));
    }
  }
  results.sort((a, b) => b.score.compareTo(a.score));
  return results;
}
