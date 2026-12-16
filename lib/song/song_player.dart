import 'dart:async';

import 'package:flutter/foundation.dart';

import '../audio/audio_service.dart';
import 'chord_notes.dart';
import 'song.dart';

class _Event {
  final int section;
  final int index;
  final SongChord chord;
  const _Event(this.section, this.index, this.chord);
}

/// Plays a song section or the whole song in time, with optional looping and
/// metronome. Tempo changes take effect on the next beat.
class SongPlayer extends ChangeNotifier {
  bool playing = false;
  bool loading = false;
  bool loop = true;
  bool metronome = false;
  int? curSection;
  int? curChord;
  int _gen = 0;
  List<int> _midiFor(SongChord c) => guitarNotesFor(c);

  void stop() {
    _gen++;
    playing = false;
    loading = false;
    curSection = null;
    curChord = null;
    notifyListeners();
  }

  /// Returns when playback ends (immediately after stop(), or at the end of
  /// the song if looping is off).
  Future<void> start(Song song, int sectionIndex, bool wholeSong) async {
    if (playing || loading) return;
    final gen = ++_gen;
    final events = <_Event>[];
    final secs = wholeSong ? [for (var i = 0; i < song.sections.length; i++) i] : [sectionIndex];
    for (final si in secs) {
      if (si < 0 || si >= song.sections.length) continue;
      final chords = song.sections[si].chords;
      for (var rep = 0; rep < song.sections[si].repeats; rep++) {
        for (var ci = 0; ci < chords.length; ci++) {
          events.add(_Event(si, ci, chords[ci]));
        }
      }
    }
    if (events.isEmpty) return;

    loading = true;
    notifyListeners();
    try {
      for (final e in events) {
        await AudioService.instance.preload(_midiFor(e.chord));
      }
      await AudioService.instance.preloadClicks();
      if (gen != _gen) return;
      loading = false;
      playing = true;
      notifyListeners();

      final sw = Stopwatch()..start();
      var nextMs = 0.0;
      var beatCount = 0;
      do {
        for (final e in events) {
          if (gen != _gen) return;
          curSection = e.section;
          curChord = e.index;
          notifyListeners();
          for (var b = 0; b < e.chord.beats; b++) {
            final wait = nextMs - sw.elapsedMilliseconds;
            if (wait > 0) await Future.delayed(Duration(microseconds: (wait * 1000).round()));
            if (gen != _gen) return;
            if (b == 0) {
              unawaited(AudioService.instance.playNotes(_midiFor(e.chord)).catchError((_) {}));
            }
            if (metronome) {
              unawaited(AudioService.instance.click(accent: beatCount % song.beatsPerBar == 0).catchError((_) {}));
            }
            beatCount++;
            nextMs += 60000 / song.bpm;
          }
        }
      } while (loop && gen == _gen);
    } finally {
      if (gen == _gen) {
        playing = false;
        loading = false;
        curSection = null;
        curChord = null;
        notifyListeners();
      }
    }
  }
}
