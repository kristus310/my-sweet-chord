import '../theory/chord.dart';
import '../theory/key.dart';
import '../theory/note.dart';
import 'song.dart';

/// A chord idea for what to play next, with a plain-language reason.
class NextChord {
  final int root;
  final String symbol;
  final String roman;
  final String reason;

  /// True for chords outside the key (borrowed / chromatic): more adventurous.
  final bool borrowed;
  const NextChord(this.root, this.symbol, this.roman, this.reason, this.borrowed);

  SongChord toSongChord(int beats) => SongChord(root, symbol, beats);
  String get name => SongChord(root, symbol, 1).name;
}

class _Rule {
  final int interval; // semitones above the key's tonic
  final String symbol;
  final String reason;
  final bool spice;
  const _Rule(this.interval, this.symbol, this.reason, [this.spice = false]);
}

const _majorStart = [
  _Rule(0, '', 'Start at home: the tonic chord'),
  _Rule(9, 'm', 'Start on the relative minor for a moodier opening'),
  _Rule(5, '', 'Start on IV for an open, floating feel'),
  _Rule(7, '', 'Start on V for tension right away'),
];
const _minorStart = [
  _Rule(0, 'm', 'Start at home: the tonic chord'),
  _Rule(8, '', 'Start on bVI for a big, cinematic opening'),
  _Rule(5, 'm', 'Start on iv for a darker opening'),
];

const _majorRules = <int, List<_Rule>>{
  0: [
    _Rule(5, '', 'IV: moves away from home with an open, easy sound'),
    _Rule(7, '', 'V: builds tension that wants to resolve'),
    _Rule(9, 'm', 'vi: the relative minor, a softer emotional turn'),
    _Rule(2, 'm', 'ii: a smooth setup for V'),
    _Rule(4, 'm', 'iii: dreamy and floating'),
    _Rule(10, '', 'bVII: borrowed from Mixolydian, a classic rock sound', true),
    _Rule(5, 'm', 'iv: borrowed minor four, bittersweet', true),
  ],
  2: [
    _Rule(7, '', 'V: the classic ii to V move'),
    _Rule(7, '7', 'V7: stronger pull back to I'),
    _Rule(5, '', 'IV: a softer step sideways'),
    _Rule(0, '', 'I: resolves early, relaxed'),
  ],
  4: [
    _Rule(9, 'm', 'vi: falling-thirds motion, very natural'),
    _Rule(5, '', 'IV: a warm step up'),
    _Rule(2, 'm', 'ii: heads towards V'),
  ],
  5: [
    _Rule(7, '', 'V: the classic IV to V lift'),
    _Rule(0, '', 'I: the "amen" resolution'),
    _Rule(2, 'm', 'ii: gentle step'),
    _Rule(10, '', 'bVII: borrowed, rock sound', true),
    _Rule(5, 'm', 'iv: borrowed minor four, a wistful turn', true),
  ],
  7: [
    _Rule(0, '', 'I: resolution, home again'),
    _Rule(9, 'm', 'vi: deceptive cadence, the ear expects I but gets a surprise'),
    _Rule(5, '', 'IV: stays open, avoids resolving yet'),
  ],
  9: [
    _Rule(5, '', 'IV: the most common move after vi'),
    _Rule(2, 'm', 'ii: leads towards V'),
    _Rule(7, '', 'V: builds tension'),
    _Rule(4, 'm', 'iii: falling steps'),
    _Rule(0, '', 'I: back to the tonic'),
  ],
  11: [
    _Rule(0, '', 'I: the diminished chord resolves to home'),
  ],
  10: [
    _Rule(5, '', 'IV: bVII to IV is a rock staple', true),
    _Rule(0, '', 'I: bVII to I, the "Mixolydian" cadence', true),
    _Rule(7, '', 'V'),
  ],
  8: [
    _Rule(10, '', 'bVII: bVI to bVII to I is huge and anthemic', true),
    _Rule(0, '', 'I'),
    _Rule(5, 'm', 'iv: minor iv and bVI go well together', true),
  ],
};
const _majorFallback = [
  _Rule(0, '', 'Back to the tonic'),
  _Rule(5, '', 'IV: an easy move'),
  _Rule(7, '', 'V: builds tension'),
  _Rule(9, 'm', 'vi: relative minor'),
];

const _minorRules = <int, List<_Rule>>{
  0: [
    _Rule(5, 'm', 'iv: the classic minor-key move'),
    _Rule(8, '', 'bVI: wide and dramatic'),
    _Rule(10, '', 'bVII: strong and driving'),
    _Rule(3, '', 'bIII: the relative major, a lift of light'),
    _Rule(7, 'm', 'v: natural minor five, softer'),
    _Rule(7, '', 'V: major five from harmonic minor, a stronger pull home', true),
  ],
  2: [
    _Rule(7, '', 'V: ii-half-diminished to V is the minor cadence', true),
  ],
  3: [
    _Rule(10, '', 'bVII: keeps the rising feeling'),
    _Rule(5, 'm', 'iv'),
    _Rule(8, '', 'bVI'),
  ],
  5: [
    _Rule(7, '', 'V: major five makes a strong cadence back to i', true),
    _Rule(0, 'm', 'i: home'),
    _Rule(10, '', 'bVII'),
    _Rule(8, '', 'bVI'),
  ],
  7: [
    _Rule(0, 'm', 'i: resolution'),
    _Rule(8, '', 'bVI: deceptive, avoids resolving'),
    _Rule(5, 'm', 'iv'),
  ],
  8: [
    _Rule(10, '', 'bVII: bVI to bVII to i is a rock staple'),
    _Rule(3, '', 'bIII'),
    _Rule(5, 'm', 'iv'),
    _Rule(7, '', 'V: leads back home with tension', true),
  ],
  10: [
    _Rule(8, '', 'bVI: descending steps'),
    _Rule(0, 'm', 'i: home'),
    _Rule(3, '', 'bIII'),
  ],
};
const _minorFallback = [
  _Rule(0, 'm', 'Back to the tonic'),
  _Rule(5, 'm', 'iv'),
  _Rule(8, '', 'bVI'),
  _Rule(10, '', 'bVII'),
];

/// Ideas for the next chord, given the song's key and the previous chord.
/// Chords from the key come first; borrowed ones are marked.
List<NextChord> suggestNext({required int tonic, required bool minor, SongChord? last, int max = 7}) {
  final List<_Rule> rules;
  if (last == null) {
    rules = minor ? _minorStart : _majorStart;
  } else {
    final table = minor ? _minorRules : _majorRules;
    rules = table[pc(last.root - tonic)] ?? (minor ? _minorFallback : _majorFallback);
  }
  final out = <NextChord>[];
  for (final r in rules) {
    final root = pc(tonic + r.interval);
    final q = qualityBySymbol(r.symbol)!;
    if (last != null && last.root == root && last.symbol == r.symbol) continue;
    out.add(NextChord(root, r.symbol, romanNumeral(tonic, root, q), r.reason, r.spice));
  }
  final ordered = [...out.where((n) => !n.borrowed), ...out.where((n) => n.borrowed)];
  return ordered.take(max).toList();
}

class CapoOption {
  final int capo;
  final List<String> shapes;
  final double score;
  const CapoOption(this.capo, this.shapes, this.score);
}

const _easyShapes = <String, double>{
  'C': 1, 'D': 1, 'E': 1, 'G': 1, 'A': 1,
  'Am': 1, 'Em': 1, 'Dm': 1,
  'E7': 1, 'A7': 1, 'D7': 1, 'G7': 1, 'C7': 1, 'B7': 0.8,
  'Cmaj7': 1, 'Fmaj7': 0.8, 'Am7': 1, 'Em7': 1, 'Dm7': 0.9,
  'Asus2': 1, 'Asus4': 1, 'Dsus2': 1, 'Dsus4': 1, 'Esus4': 1,
  'Cadd9': 1, 'Gadd9': 0.8,
  'F': 0.4, 'Bm': 0.4, 'B': 0.2,
};

/// Capo positions that turn the chords into easy open shapes, best first.
/// The chords are treated as the sounding chords (what the audience hears).
List<CapoOption> suggestCapo(List<SongChord> chords, {int maxCapo = 7}) {
  if (chords.isEmpty) return [];
  final distinct = <String, SongChord>{for (final c in chords) '${c.root}${c.symbol}': c}.values.toList();
  final options = <CapoOption>[];
  for (var capo = 0; capo <= maxCapo; capo++) {
    final shapes = <String>[];
    var score = 0.0;
    for (final c in distinct) {
      final q = c.quality;
      final name = '${tonicName(pc(c.root - capo), minor: q.isMinorish)}${q.symbol}';
      shapes.add(name);
      score += _easyShapes[name] ?? 0;
    }
    options.add(CapoOption(capo, shapes, score / distinct.length - capo * 0.05));
  }
  options.sort((a, b) => b.score.compareTo(a.score));
  return options;
}
