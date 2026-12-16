import 'chord.dart';
import 'note.dart';

/// A chord name as the Song tab and Key finder can read it: the "(no5)" and
/// "(no root)" notes are dropped, and double-sharp/flat bass notes are
/// simplified ("Cdim7/Bbb" becomes "Cdim7/A").
String plainChordName(String name) {
  var s = name.replaceAll('(no5)', '').replaceAll('(no root)', '');
  final m = RegExp(r'/([A-Ga-g][#b]*)$').firstMatch(s);
  if (m != null) {
    final bass = m.group(1)!;
    final p = parseNote(bass[0].toUpperCase() + bass.substring(1));
    if (p != null && bass.length > 2) {
      s = '${s.substring(0, m.start)}/${bass.contains('b') ? flatName(p) : sharpName(p)}';
    }
  }
  return s;
}

class ChordListResult {
  final List<ChordInput> chords;
  final List<String> unrecognised;
  const ChordListResult(this.chords, this.unrecognised);
}

/// Reads chords separated by spaces, commas, bars or new lines:
/// "Am F C G" or "Am, F | C, G".
ChordListResult parseChordList(String text) {
  final chords = <ChordInput>[];
  final bad = <String>[];
  for (final t in text.split(RegExp(r'[\s,|]+'))) {
    if (t.isEmpty) continue;
    final c = ChordInput.parse(t);
    if (c == null) {
      bad.add(t);
    } else {
      chords.add(c);
    }
  }
  return ChordListResult(chords, bad);
}
