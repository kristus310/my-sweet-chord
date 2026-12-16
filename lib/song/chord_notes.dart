import '../theory/voicing.dart';
import 'song.dart';

final Map<String, List<int>> _cache = {};

/// The guitar notes (MIDI) used to play or export a song chord:
/// the best-scoring voicing, or a plain root-position chord as a fallback.
List<int> guitarNotesFor(SongChord c) {
  return _cache.putIfAbsent('${c.root}|${c.symbol}', () {
    final v = generateVoicings(root: c.root, quality: c.quality, minStrings: 4, limit: 1);
    return v.isNotEmpty ? v.first.midi : rootPositionMidi(c.root, c.quality.intervals);
  });
}
