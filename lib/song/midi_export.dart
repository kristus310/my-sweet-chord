import 'dart:convert';
import 'dart:typed_data';

import 'chord_notes.dart';
import 'song.dart';

/// MIDI variable-length quantity encoding.
List<int> vlq(int value) {
  var v = value;
  final bytes = <int>[v & 0x7F];
  v >>= 7;
  while (v > 0) {
    bytes.insert(0, (v & 0x7F) | 0x80);
    v >>= 7;
  }
  return bytes;
}

class _Ev {
  final int tick;
  final int order; // note-offs (0) before note-ons (1) on the same tick
  final int seq;
  final List<int> bytes;
  const _Ev(this.tick, this.order, this.seq, this.bytes);
}

/// Standard MIDI file (format 0, one track): tempo, time signature, steel
/// guitar, and every chord strummed in order. Drop it into any DAW.
Uint8List songToMidi(Song song, {int ticksPerBeat = 480}) {
  final events = <_Ev>[];
  var seq = 0;
  var tick = 0;
  for (final s in song.sections) {
    for (final c in [for (var r = 0; r < s.repeats; r++) ...s.chords]) {
      final notes = guitarNotesFor(c);
      final dur = c.beats * ticksPerBeat;
      for (var i = 0; i < notes.length; i++) {
        final vel = (88 - i * 2).clamp(1, 127).toInt();
        events.add(_Ev(tick + i * 10, 1, seq++, [0x90, notes[i], vel]));
        events.add(_Ev(tick + dur, 0, seq++, [0x80, notes[i], 0]));
      }
      tick += dur;
    }
  }
  events.sort((a, b) {
    var c = a.tick.compareTo(b.tick);
    if (c != 0) return c;
    c = a.order.compareTo(b.order);
    return c != 0 ? c : a.seq.compareTo(b.seq);
  });

  final track = BytesBuilder();
  void meta(int type, List<int> data) => track.add([0x00, 0xFF, type, ...vlq(data.length), ...data]);

  meta(0x03, utf8.encode(song.title));
  final us = (60000000 / song.bpm).round();
  meta(0x51, [(us >> 16) & 0xFF, (us >> 8) & 0xFF, us & 0xFF]);
  meta(0x58, [song.beatsPerBar, 2, 24, 8]);
  track.add([0x00, 0xC0, 25]); // program: acoustic guitar (steel)
  var last = 0;
  for (final e in events) {
    track.add([...vlq(e.tick - last), ...e.bytes]);
    last = e.tick;
  }
  track.add([0x00, 0xFF, 0x2F, 0x00]);

  final body = track.toBytes();
  final out = BytesBuilder()
    ..add(utf8.encode('MThd'))
    ..add([0, 0, 0, 6, 0, 0, 0, 1, (ticksPerBeat >> 8) & 0xFF, ticksPerBeat & 0xFF])
    ..add(utf8.encode('MTrk'))
    ..add([(body.length >> 24) & 0xFF, (body.length >> 16) & 0xFF, (body.length >> 8) & 0xFF, body.length & 0xFF])
    ..add(body);
  return out.toBytes();
}
