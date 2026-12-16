import 'dart:math';

import 'chord.dart';
import 'note.dart';
import 'tuning.dart';

/// One playable way to finger a chord. [frets] is lowest string first:
/// null = muted, 0 = open (or at the capo), n = n frets above the capo.
class Voicing {
  final int root;
  final ChordQuality quality;
  final List<int?> frets;
  final List<int> midi;
  final int bassPc;
  final int fingers;
  final int? barreFret;
  final int barreFrom;
  final int barreTo;
  final double score;

  Voicing({
    required this.root,
    required this.quality,
    required this.frets,
    required this.midi,
    required this.bassPc,
    required this.fingers,
    required this.barreFret,
    required this.barreFrom,
    required this.barreTo,
    required this.score,
  });

  bool get hasBarre => barreFret != null;
  bool get isRootPosition => bassPc == root;
  bool get usesOpenStrings => frets.contains(0);

  /// Lowest fretted position, or 0 if the shape has no fretted notes.
  int get lowestFret {
    var m = 0;
    for (final f in frets) {
      if (f != null && f > 0 && (m == 0 || f < m)) m = f;
    }
    return m;
  }

  String get fretString => frets.map((f) => f ?? 'x').join(' ');

  /// Chord name for this exact shape, e.g. "C", "C/E", "C13(no5)".
  ChordMatch toMatch() {
    final pcs = midi.map(pc).toSet();
    return ChordMatch(
      root: root,
      bass: bassPc,
      quality: quality,
      omitsFifth: quality.intervals.length >= 4 &&
          quality.intervals.contains(7) &&
          !pcs.contains(pc(root + 7)),
      score: score,
      pitchClasses: pcs,
    );
  }
}

class _Fing {
  final int fingers;
  final int? barreFret;
  final int from;
  final int to;
  const _Fing(this.fingers, this.barreFret, this.from, this.to);
}

/// Works out how many fingers a shape needs, using a barre if that is the
/// only way. Returns null if the shape is not physically playable.
_Fing? _analyze(List<int?> frets) {
  final fretted = <int>[];
  for (var i = 0; i < frets.length; i++) {
    final f = frets[i];
    if (f != null && f > 0) fretted.add(i);
  }
  if (fretted.length <= 4) return _Fing(fretted.length, null, 0, 0);
  final m = fretted.map((i) => frets[i]!).reduce(min);
  final atMin = [
    for (final i in fretted)
      if (frets[i] == m) i
  ];
  if (atMin.length < 2) return null;
  final from = atMin.first, to = atMin.last;
  for (var i = from; i <= to; i++) {
    final f = frets[i];
    if (f == null || f < m) return null; // open/muted string under the barre
  }
  final others = fretted.where((i) => frets[i]! > m).length;
  final fingers = 1 + others;
  if (fingers > 4) return null;
  return _Fing(fingers, m, from, to);
}

/// Fingers needed for any shape, and its barre if it needs one. Returns null
/// if the shape cannot be played with four fingers.
({int fingers, int? barreFret, int barreFrom, int barreTo})? analyzeShape(List<int?> frets) {
  final f = _analyze(frets);
  if (f == null) return null;
  return (fingers: f.fingers, barreFret: f.barreFret, barreFrom: f.from, barreTo: f.to);
}

/// Finds playable voicings of a chord, best first.
///
/// Rules: every chord tone must be present (the 5th may be omitted in chords
/// of 4+ notes), sounded strings are contiguous (no muted strings in the
/// middle), the fretted notes fit within [maxSpan]+1 frets, and the shape
/// needs at most 4 fingers (a barre counts as one).
List<Voicing> generateVoicings({
  required int root,
  required ChordQuality quality,
  Tuning tuning = Tuning.standard,
  int capo = 0,
  int maxFret = 15,
  int maxSpan = 3,
  int minStrings = 4,
  bool rootInBass = false,
  bool allowOpen = true,
  bool allowGaps = false,
  int limit = 60,
}) {
  final chordPcs = {for (final i in quality.intervals) pc(root + i)};
  final optional = (quality.intervals.length >= 4 && quality.intervals.contains(7))
      ? {pc(root + 7)}
      : <int>{};
  final required = chordPcs.difference(optional);
  final n = tuning.midi.length;
  final seen = <String>{};
  final out = <Voicing>[];

  for (var s = 1; s <= maxFret - maxSpan; s++) {
    final openOk = allowOpen && s <= 4;
    final cands = <List<int?>>[];
    for (var i = 0; i < n; i++) {
      final list = <int?>[null];
      void tryFret(int f) {
        if (f <= maxFret && chordPcs.contains(pc(tuning.midi[i] + capo + f))) list.add(f);
      }

      if (openOk) tryFret(0);
      for (var f = s; f <= s + maxSpan; f++) {
        tryFret(f);
      }
      cands.add(list);
    }

    final cur = List<int?>.filled(n, null);

    void dfs(int i, bool started, bool ended) {
      if (i == n) {
        final midi = <int>[];
        for (var k = 0; k < n; k++) {
          final f = cur[k];
          if (f != null) midi.add(tuning.midi[k] + capo + f);
        }
        if (midi.length < minStrings) return;
        final pcs = midi.map(pc).toSet();
        if (!pcs.containsAll(required)) return;
        final bass = pc(midi.reduce(min));
        if (rootInBass && bass != root) return;
        final key = cur.map((f) => f ?? 'x').join(',');
        if (seen.contains(key)) return;
        final fing = _analyze(cur);
        if (fing == null) return;
        seen.add(key);

        final frets = List<int?>.of(cur);
        final lowest = frets.whereType<int>().where((f) => f > 0).fold<int>(0, (a, f) => a == 0 || f < a ? f : a);
        var score = 0.0;
        if (bass == root) score += 40;
        score += midi.length * 6;
        score -= fing.fingers * 3;
        score -= lowest * 0.6;
        if (pcs.contains(pc(root + 7))) score += 5;
        if (frets.contains(0)) score += 6;
        if (fing.barreFret != null) score -= 4;
        var firstS = -1, lastS = -1;
        for (var k = 0; k < n; k++) {
          if (cur[k] != null) {
            if (firstS < 0) firstS = k;
            lastS = k;
          }
        }
        score -= ((lastS - firstS + 1) - midi.length) * 4; // muted strings in the middle
        out.add(Voicing(
          root: root,
          quality: quality,
          frets: frets,
          midi: midi,
          bassPc: bass,
          fingers: fing.fingers,
          barreFret: fing.barreFret,
          barreFrom: fing.from,
          barreTo: fing.to,
          score: score,
        ));
        return;
      }
      for (final f in cands[i]) {
        if (f == null) {
          cur[i] = null;
          dfs(i + 1, started, started);
        } else {
          if (ended && !allowGaps) continue;
          cur[i] = f;
          dfs(i + 1, true, false);
        }
      }
      cur[i] = null;
    }

    dfs(0, false, false);
  }

  out.sort((a, b) => b.score.compareTo(a.score));
  return out.take(limit).toList();
}

/// Root-position block chord around middle C, for playing chords that have no
/// guitar shape attached (diatonic chord lists, etc.).
List<int> rootPositionMidi(int root, Iterable<int> intervals, {int base = 48}) {
  final r = base + pc(root);
  return [for (final i in intervals) r + i];
}
