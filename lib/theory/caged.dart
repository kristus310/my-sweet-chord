import 'note.dart';

/// One of the five open major chord shapes the CAGED system is built on.
class CagedShape {
  final String name; // C, A, G, E or D
  final int rootPc; // the chord the open shape plays (C = 0, A = 9...)
  final List<int?> frets; // standard tuning, low string first; null = muted
  const CagedShape(this.name, this.rootPc, this.frets);
}

const cagedShapes = [
  CagedShape('C', 0, [null, 3, 2, 0, 1, 0]),
  CagedShape('A', 9, [null, 0, 2, 2, 2, 0]),
  CagedShape('G', 7, [3, 2, 0, 0, 0, 3]),
  CagedShape('E', 4, [0, 2, 2, 1, 0, 0]),
  CagedShape('D', 2, [null, null, 0, 2, 3, 2]),
];

const _standardMidi = [40, 45, 50, 55, 59, 64];

/// A CAGED shape slid up the neck to play a particular major chord.
class CagedPlacement {
  final String shape;
  final int offset; // how many frets the open shape was moved up
  final List<int?> frets;
  const CagedPlacement(this.shape, this.offset, this.frets);

  Iterable<int> get _sounded => frets.whereType<int>();

  /// Lowest fret used, counting open strings as 0.
  int get minFret => _sounded.reduce((a, b) => a < b ? a : b);
  int get maxFret => _sounded.reduce((a, b) => a > b ? a : b);

  /// Lowest fretted position (ignores open strings); 0 if none.
  int get lowFret {
    var m = 0;
    for (final f in _sounded) {
      if (f > 0 && (m == 0 || f < m)) m = f;
    }
    return m;
  }

  List<int> get midi => [
        for (var s = 0; s < frets.length; s++)
          if (frets[s] != null) _standardMidi[s] + frets[s]!
      ];
}

/// The CAGED shapes for a major chord, in the order they appear going up the
/// neck. Shapes repeat every 12 frets; only those that fit within [fretCount]
/// are returned. Standard tuning only.
List<CagedPlacement> cagedPlacements(int rootPc, {int fretCount = 12}) {
  final out = <CagedPlacement>[];
  for (final shape in cagedShapes) {
    final base = pc(rootPc - shape.rootPc);
    for (final offset in [base, base + 12]) {
      final frets = [for (final f in shape.frets) f == null ? null : f + offset];
      final p = CagedPlacement(shape.name, offset, frets);
      if (p.maxFret <= fretCount) out.add(p);
    }
  }
  out.sort((a, b) => a.minFret.compareTo(b.minFret));
  return out;
}
