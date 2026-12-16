import 'chord.dart';
import 'key.dart';
import 'note.dart';

/// A chord from outside the key, with a plain-language explanation.
class ColorChord {
  final int root;
  final String symbol;
  final String roman;
  final String group;
  final String why;
  const ColorChord(this.root, this.symbol, this.roman, this.group, this.why);

  String get name => '${tonicName(root, minor: (qualityBySymbol(symbol) ?? chordQualities.first).isMinorish)}$symbol';
  ChordQuality get quality => qualityBySymbol(symbol) ?? chordQualities.first;
}

class _R {
  final int interval;
  final String symbol;
  final String? roman; // override for secondary dominants
  final String why;
  const _R(this.interval, this.symbol, this.why, [this.roman]);
}

const groupBorrowedMinor = 'Borrowed from the parallel minor';
const groupBorrowedMajor = 'Borrowed from the parallel major';
const groupSecondary = 'Secondary dominants (the V of another chord)';

const _majorBorrowed = [
  _R(5, 'm', 'The sad version of IV. Try IV to iv to I: bittersweet.'),
  _R(8, '', 'Big and cinematic. Great in bVI to bVII to I.'),
  _R(10, '', 'The classic rock sound (Mixolydian). Try bVII to IV to I.'),
  _R(3, '', 'A dark lift: a major chord a minor third above home.'),
  _R(0, 'm', 'Turns home minor for a sudden shadow.'),
  _R(2, 'm7b5', 'Half-diminished ii from minor: a darker route into V.'),
  _R(1, '', 'Neapolitan chord: dramatic and classical, leads to V.'),
];
const _majorSecondary = [
  _R(2, '7', 'Pulls strongly towards V.', 'V7/V'),
  _R(4, '7', 'Pulls towards vi, a minor-key moment inside a major key.', 'V7/vi'),
  _R(9, '7', 'Pulls towards ii.', 'V7/ii'),
  _R(11, '7', 'Pulls towards iii.', 'V7/iii'),
  _R(0, '7', 'Pulls towards IV, and sounds bluesy.', 'V7/IV'),
];
const _minorBorrowed = [
  _R(5, '', 'Dorian lift: a major IV inside a minor key sounds hopeful.'),
  _R(0, '', 'Picardy third: ending on a major tonic.'),
  _R(7, '', 'Major V (from harmonic minor): a stronger pull back home.'),
  _R(7, '7', 'V7: the strongest pull back to i.'),
  _R(1, '', 'Neapolitan chord: dramatic and classical, leads to V.'),
];
const _minorSecondary = [
  _R(0, '7', 'Pulls towards iv.', 'V7/iv'),
  _R(10, '7', 'Pulls towards bIII, the relative major.', 'V7/III'),
  _R(3, '7', 'Pulls towards bVI.', 'V7/VI'),
  _R(5, '7', 'Pulls towards bVII.', 'V7/VII'),
  _R(2, '7', 'Pulls towards V.', 'V7/V'),
];

/// Chords that are not in the key but work well in it.
List<ColorChord> colorChords(int tonic, bool minor) {
  ColorChord make(_R r, String group) {
    final root = pc(tonic + r.interval);
    final q = qualityBySymbol(r.symbol)!;
    return ColorChord(root, r.symbol, r.roman ?? romanNumeral(tonic, root, q), group, r.why);
  }

  return [
    for (final r in minor ? _minorBorrowed : _majorBorrowed) make(r, minor ? groupBorrowedMajor : groupBorrowedMinor),
    for (final r in minor ? _minorSecondary : _majorSecondary) make(r, groupSecondary),
  ];
}
