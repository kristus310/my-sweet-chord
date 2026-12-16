import 'chord.dart';
import 'key.dart';
import 'note.dart';

/// "C major", "A minor", "D dorian"...
String keyDisplayName(int tonic, ScaleType scale) {
  final minor = scale.isMinorish;
  if (scale == major) return '${tonicName(tonic, minor: false)} major';
  if (scale == naturalMinor) return '${tonicName(tonic, minor: true)} minor';
  return '${tonicName(tonic, minor: minor)} ${scale.name.toLowerCase()}';
}

class ModulationIdea {
  final String title;
  final int tonic;
  final ScaleType scale;
  final String why;
  const ModulationIdea(this.title, this.tonic, this.scale, this.why);
  String get keyName => keyDisplayName(tonic, scale);
}

Set<int> _pcs(int tonic, ScaleType s) => {for (final i in s.intervals) pc(tonic + i)};

/// Common destinations for a key change from the given key, with a note on
/// how many notes the two keys share (more shared notes = smoother change).
List<ModulationIdea> modulationIdeas(int tonic, ScaleType scale) {
  final minor = scale.isMinorish;
  final cur = _pcs(tonic, scale);
  ModulationIdea make(String title, int t, ScaleType s, String why) {
    final shared = cur.intersection(_pcs(t, s)).length;
    return ModulationIdea(title, t, s, '$why Shares $shared of ${cur.length} notes.');
  }

  return [
    if (!minor)
      make('Relative minor', pc(tonic + 9), naturalMinor, 'Same notes, new home: the mood turns inward.')
    else
      make('Relative major', pc(tonic + 3), major, 'Same notes, new home: the mood lifts.'),
    make('Parallel ${minor ? 'major' : 'minor'}', tonic, minor ? major : naturalMinor,
        'Same home note, opposite colour.'),
    make('Up a fifth', pc(tonic + 7), scale, 'The classic gentle lift. A very close relative.'),
    make('Down a fifth', pc(tonic + 5), scale, 'Relaxed and warm. A very close relative.'),
    make('Up a whole step', pc(tonic + 2), scale, 'The pop "last chorus" lift.'),
    make('Up a half step', pc(tonic + 1), scale, 'A dramatic ballad lift.'),
    make('Up a minor third', pc(tonic + 3), scale, 'A bigger, brighter jump.'),
  ];
}

/// A chord that exists in both keys, so it can "turn the corner" between them.
class PivotChord {
  final int root;
  final ChordQuality quality;
  final String name;
  final String romanFrom;
  final String romanTo;
  const PivotChord(this.root, this.quality, this.name, this.romanFrom, this.romanTo);
}

/// Triads that belong to both keys (7-note scales only).
List<PivotChord> pivotChords(int tonicA, ScaleType a, int tonicB, ScaleType b) {
  if (a.intervals.length != 7 || b.intervals.length != 7) return [];
  final ca = diatonicChords(tonicA, a);
  final cb = diatonicChords(tonicB, b);
  return [
    for (final x in ca)
      for (final y in cb)
        if (x.root == y.root && x.triad != null && x.triad == y.triad)
          PivotChord(x.root, x.triad!, x.triadName, x.roman, y.roman),
  ];
}
