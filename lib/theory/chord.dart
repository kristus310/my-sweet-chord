import 'note.dart';

/// A chord type: a name, a symbol, and its interval set (semitones from root).
/// [penalty] makes rarer/more complex interpretations rank lower on ties.
class ChordQuality {
  final String symbol;
  final String name;
  final List<int> intervals;
  final int penalty;
  const ChordQuality(this.symbol, this.name, this.intervals, this.penalty);

  Set<int> get intervalSet => intervals.toSet();

  /// Has a minor-type third and no major third (m, dim, m7b5, m9...).
  bool get isMinorish => intervals.contains(3) && !intervals.contains(4);
}

const List<ChordQuality> chordQualities = [
  ChordQuality('', 'major', [0, 4, 7], 0),
  ChordQuality('m', 'minor', [0, 3, 7], 0),
  ChordQuality('5', 'power chord', [0, 7], 3),
  ChordQuality('dim', 'diminished', [0, 3, 6], 2),
  ChordQuality('aug', 'augmented', [0, 4, 8], 2),
  ChordQuality('sus2', 'suspended 2nd', [0, 2, 7], 2),
  ChordQuality('sus4', 'suspended 4th', [0, 5, 7], 2),
  ChordQuality('6', 'major 6th', [0, 4, 7, 9], 3),
  ChordQuality('m6', 'minor 6th', [0, 3, 7, 9], 3),
  ChordQuality('7', 'dominant 7th', [0, 4, 7, 10], 2),
  ChordQuality('maj7', 'major 7th', [0, 4, 7, 11], 2),
  ChordQuality('m7', 'minor 7th', [0, 3, 7, 10], 2),
  ChordQuality('mMaj7', 'minor-major 7th', [0, 3, 7, 11], 4),
  ChordQuality('dim7', 'diminished 7th', [0, 3, 6, 9], 3),
  ChordQuality('m7b5', 'half-diminished 7th', [0, 3, 6, 10], 3),
  ChordQuality('aug7', 'augmented 7th', [0, 4, 8, 10], 4),
  ChordQuality('maj7#5', 'major 7th #5', [0, 4, 8, 11], 5),
  ChordQuality('7b5', 'dominant 7th b5', [0, 4, 6, 10], 5),
  ChordQuality('7sus4', 'dominant 7th sus4', [0, 5, 7, 10], 4),
  ChordQuality('add9', 'add 9', [0, 2, 4, 7], 3),
  ChordQuality('madd9', 'minor add 9', [0, 2, 3, 7], 4),
  ChordQuality('6/9', '6 add 9', [0, 2, 4, 7, 9], 4),
  ChordQuality('9', 'dominant 9th', [0, 2, 4, 7, 10], 4),
  ChordQuality('maj9', 'major 9th', [0, 2, 4, 7, 11], 4),
  ChordQuality('m9', 'minor 9th', [0, 2, 3, 7, 10], 4),
  ChordQuality('11', 'dominant 11th', [0, 2, 4, 5, 7, 10], 6),
  ChordQuality('m11', 'minor 11th', [0, 2, 3, 5, 7, 10], 6),
  ChordQuality('13', 'dominant 13th', [0, 2, 4, 7, 9, 10], 6),
  ChordQuality('maj13', 'major 13th', [0, 2, 4, 7, 9, 11], 6),
  ChordQuality('m13', 'minor 13th', [0, 2, 3, 7, 9, 10], 6),
  ChordQuality('7b9', 'dominant 7th b9', [0, 1, 4, 7, 10], 5),
  ChordQuality('7#9', 'dominant 7th #9', [0, 3, 4, 7, 10], 5),
  ChordQuality('7#11', 'dominant 7th #11', [0, 4, 6, 7, 10], 5),
  ChordQuality('maj7#11', 'major 7th #11', [0, 4, 6, 7, 11], 5),
  ChordQuality('9sus4', 'dominant 9th sus4', [0, 2, 5, 7, 10], 5),
  ChordQuality('add11', 'add 11', [0, 4, 5, 7], 5),
  ChordQuality('madd11', 'minor add 11', [0, 3, 5, 7], 5),
  ChordQuality('maj7b5', 'major 7th b5', [0, 4, 6, 11], 6),
  ChordQuality('m7#5', 'minor 7th #5', [0, 3, 8, 10], 6),
  ChordQuality('mMaj9', 'minor-major 9th', [0, 2, 3, 7, 11], 6),
  ChordQuality('m6/9', 'minor 6/9', [0, 2, 3, 7, 9], 6),
  ChordQuality('m9b5', 'minor 9th b5', [0, 2, 3, 6, 10], 6),
  ChordQuality('maj7sus4', 'major 7th sus4', [0, 5, 7, 11], 5),
  ChordQuality('sus4add9', 'sus4 add 9', [0, 2, 5, 7], 5),
  ChordQuality('maj9#11', 'major 9th #11', [0, 2, 4, 6, 7, 11], 7),
  ChordQuality('9b5', 'dominant 9th b5', [0, 2, 4, 6, 10], 6),
  ChordQuality('9#5', 'dominant 9th #5', [0, 2, 4, 8, 10], 6),
  ChordQuality('7#5#9', 'dominant 7th #5 #9', [0, 3, 4, 8, 10], 6),
  ChordQuality('7#5b9', 'dominant 7th #5 b9', [0, 1, 4, 8, 10], 6),
  ChordQuality('7b5b9', 'dominant 7th b5 b9', [0, 1, 4, 6, 10], 6),
  ChordQuality('13b9', 'dominant 13th b9', [0, 1, 4, 7, 9, 10], 7),
  ChordQuality('dimMaj7', 'diminished major 7th', [0, 3, 6, 11], 6),
  ChordQuality('6sus4', '6 sus4', [0, 5, 7, 9], 5),
  ChordQuality('m7b9', 'minor 7th b9', [0, 1, 3, 7, 10], 6),
  ChordQuality('mb6', 'minor b6', [0, 3, 7, 8], 5),
  ChordQuality('(b5)', 'major b5', [0, 4, 6], 3),
  ChordQuality('add#11', 'add #11', [0, 4, 6, 7], 5),
  ChordQuality('sus2#5', 'suspended 2nd #5', [0, 2, 8], 4),
];

ChordQuality? qualityBySymbol(String symbol) {
  for (final q in chordQualities) {
    if (q.symbol == symbol) return q;
  }
  return null;
}

/// Exact lookup by interval set (used for diatonic chord building).
ChordQuality? qualityForIntervals(Set<int> set) {
  for (final q in chordQualities) {
    if (q.intervals.length == set.length && set.containsAll(q.intervals)) return q;
  }
  return null;
}

/// Context-sensitive degree label for an interval inside a chord
/// (so the 2 in an add9 is "9", but in sus2 it is "2").
String degreeLabel(int semis, Set<int> s) {
  switch (semis) {
    case 0:
      return '1';
    case 1:
      return 'b9';
    case 2:
      return (s.contains(3) || s.contains(4) || s.contains(10) || s.contains(11)) ? '9' : '2';
    case 3:
      return s.contains(4) ? '#9' : 'b3';
    case 4:
      return '3';
    case 5:
      return (s.contains(3) || s.contains(4)) ? '11' : '4';
    case 6:
      return s.contains(7) ? '#11' : 'b5';
    case 7:
      return '5';
    case 8:
      return s.contains(7) ? 'b13' : '#5';
    case 9:
      if (s.contains(3) && s.contains(6) && !s.contains(7) && !s.contains(10) && !s.contains(11)) {
        return 'bb7';
      }
      return (s.contains(10) || s.contains(11)) ? '13' : '6';
    case 10:
      return 'b7';
    default:
      return '7';
  }
}

class ChordTone {
  final int pc;
  final String note;
  final String degree;
  const ChordTone(this.pc, this.note, this.degree);
}

class ChordMatch {
  final int root;
  final int bass;
  final ChordQuality quality;
  final bool omitsFifth;
  final bool omitsRoot;
  final bool omitsThird;
  final double score;
  final Set<int> pitchClasses;

  ChordMatch({
    required this.root,
    required this.bass,
    required this.quality,
    required this.omitsFifth,
    required this.score,
    required this.pitchClasses,
    this.omitsRoot = false,
    this.omitsThird = false,
  });

  late final String rootName = tonicName(root, minor: quality.isMinorish);

  /// Chord tones with correct enharmonic spelling (Cdim7 = C Eb Gb Bbb).
  late final List<ChordTone> tones = _buildTones();

  List<ChordTone> _buildTones() {
    final rel = pitchClasses.map((p) => pc(p - root)).toList()..sort();
    final relSet = rel.toSet();
    // with a note left out, name the others as the full chord would
    final ctx = (omitsFifth || omitsThird) ? {...relSet, ...quality.intervalSet} : relSet;
    final rootLetter = letterIndex(rootName);
    return [
      for (final r in rel)
        () {
          final label = degreeLabel(r, ctx);
          final n = int.parse(label.replaceAll(RegExp(r'[^0-9]'), ''));
          return ChordTone(pc(root + r), spell(pc(root + r), rootLetter + (n - 1) % 7), label);
        }()
    ];
  }

  String get name {
    final slash = bass != root
        ? '/${tones.firstWhere((t) => t.pc == bass, orElse: () => ChordTone(bass, rootName.contains('b') ? flatName(bass) : sharpName(bass), '')).note}'
        : '';
    return '$rootName${quality.symbol}${omitsThird && omitsFifth ? '(no3,no5)' : omitsThird ? '(no3)' : omitsFifth ? '(no5)' : ''}${omitsRoot ? '(no root)' : ''}$slash';
  }
}

/// Returns all plausible chord names for a set of pitch classes, best first.
/// [bass] is the lowest sounding pitch class; a chord whose root is the bass
/// ranks above its inversions/slash-chord readings.
List<ChordMatch> identifyChord(Set<int> pitchClasses, {int? bass}) {
  if (pitchClasses.length < 2) return [];
  final results = <ChordMatch>[];
  for (final root in pitchClasses) {
    final rel = pitchClasses.map((p) => pc(p - root)).toSet();
    for (final q in chordQualities) {
      final qs = q.intervalSet;
      bool same(Set<int> a) => rel.length == a.length && rel.containsAll(a);
      final exact = same(qs);
      var omit5 = false, omit3 = false;
      if (!exact && q.intervals.length >= 4) {
        final qs5 = qs.difference({7});
        if (qs.contains(7) && same(qs5)) {
          omit5 = true;
        } else if (qs.contains(4) && rel.length >= 3) {
          // shell voicings without the 3rd (and maybe the 5th), e.g. B F A = B7b5(no3)
          final qs3 = qs.difference({4});
          if (same(qs3)) {
            omit3 = true;
          } else if (qs.contains(7) && same(qs3.difference({7}))) {
            omit3 = true;
            omit5 = true;
          }
        }
      }
      if (!exact && !omit5 && !omit3) continue;
      var score = exact ? 100.0 : (omit3 ? 55.0 : 70.0);
      if (bass == null || bass == root) score += 30;
      score -= q.penalty * 2;
      results.add(ChordMatch(
        root: root,
        bass: bass ?? root,
        quality: q,
        omitsFifth: omit5,
        omitsThird: omit3,
        score: score,
        pitchClasses: pitchClasses,
      ));
    }
  }
  // Chord over a bass note that is not part of the chord: C/D, F/G, Am/B...
  if (bass != null && pitchClasses.length >= 4 && pitchClasses.contains(bass)) {
    final upper = pitchClasses.difference({bass});
    for (final root in upper) {
      final rel = upper.map((p) => pc(p - root)).toSet();
      for (final q in chordQualities) {
        final qs = q.intervalSet;
        if (q.intervals.length < 3 || rel.length != qs.length || !rel.containsAll(qs)) continue;
        results.add(ChordMatch(
          root: root,
          bass: bass,
          quality: q,
          omitsFifth: false,
          score: 95.0 - q.penalty * 2,
          pitchClasses: upper,
        ));
      }
    }
  }

  // Rootless jazz voicings of 9th/11th/13th chords: the root is implied.
  for (var r = 0; r < 12; r++) {
    if (pitchClasses.contains(r)) continue;
    final rel = pitchClasses.map((p) => pc(p - r)).toSet();
    for (final q in chordQualities) {
      if (q.intervals.length < 5) continue;
      final qs = q.intervalSet.difference({0});
      final qs5 = qs.difference({7});
      final exact = rel.length == qs.length && rel.containsAll(qs);
      final noFifth = !exact && qs5.length >= 4 && rel.length == qs5.length && rel.containsAll(qs5);
      if (!exact && !noFifth) continue;
      results.add(ChordMatch(
        root: r,
        bass: r,
        quality: q,
        omitsFifth: noFifth,
        omitsRoot: true,
        score: 45.0 - q.penalty * 2,
        pitchClasses: pitchClasses,
      ));
    }
  }

  results.sort((a, b) {
    final c = b.score.compareTo(a.score);
    return c != 0 ? c : a.name.compareTo(b.name);
  });
  return results;
}

/// A chord as typed by the user: root + quality.
class ChordInput {
  final int root;
  final ChordQuality quality;
  const ChordInput(this.root, this.quality);

  Set<int> get pitchClasses => quality.intervals.map((i) => pc(root + i)).toSet();

  String get name => '${tonicName(root, minor: quality.isMinorish)}${quality.symbol}';

  static const _aliases = <String, String>{
    'maj': '', 'M': '', 'min': 'm', '-': 'm', 'M7': 'maj7', 'min7': 'm7', '-7': 'm7',
    'dom7': '7', 'o': 'dim', '°': 'dim', 'o7': 'dim7', '°7': 'dim7', 'ø': 'm7b5',
    'ø7': 'm7b5', '+': 'aug', 'sus': 'sus4', 'add2': 'add9', 'min9': 'm9', 'M9': 'maj9',
    'mmaj7': 'mMaj7', 'minmaj7': 'mMaj7',
  };

  /// Parses "Am7", "F#m7b5", "Bbmaj7", "C/E" (bass ignored). Null if unknown.
  static ChordInput? parse(String text) {
    var s = text.trim();
    s = s.replaceFirst(RegExp(r'/[A-Ga-g][#b]?$'), '');
    final m = RegExp(r'^([A-Ga-g][#b]?)(.*)$').firstMatch(s);
    if (m == null) return null;
    final rootStr = m.group(1)!;
    final root = parseNote(rootStr[0].toUpperCase() + rootStr.substring(1));
    if (root == null) return null;
    var rest = m.group(2)!.replaceAll(RegExp(r'(omit|no)[35]$'), '');
    if (rest.startsWith('Maj')) rest = 'maj${rest.substring(3)}';
    final q = qualityBySymbol(_aliases[rest] ?? rest);
    return q == null ? null : ChordInput(root, q);
  }
}
