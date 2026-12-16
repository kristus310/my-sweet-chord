import 'package:flutter_test/flutter_test.dart';
import 'package:my_sweet_chord/song/chord_notes.dart';
import 'package:my_sweet_chord/song/midi_export.dart';
import 'package:my_sweet_chord/song/song.dart';
import 'package:my_sweet_chord/theory/borrowed.dart';

(int, int) _readVlq(List<int> b, int pos) {
  var v = 0;
  while (true) {
    final x = b[pos++];
    v = (v << 7) | (x & 0x7F);
    if ((x & 0x80) == 0) break;
  }
  return (v, pos);
}

void main() {
  test('variable-length quantities', () {
    expect(vlq(0), [0]);
    expect(vlq(127), [127]);
    expect(vlq(128), [0x81, 0x00]);
    expect(vlq(480), [0x83, 0x60]);
  });

  test('MIDI file structure', () {
    final song = Song.starter();
    final b = songToMidi(song);
    expect(String.fromCharCodes(b.sublist(0, 4)), 'MThd');
    expect((b[12] << 8) | b[13], 480);
    expect(String.fromCharCodes(b.sublist(14, 18)), 'MTrk');
    final len = (b[18] << 24) | (b[19] << 16) | (b[20] << 8) | b[21];
    expect(b.length, 22 + len);

    var pos = 22;
    final end = 22 + len;
    var tick = 0, on = 0, off = 0;
    var endSeen = false;
    while (pos < end) {
      final (delta, p1) = _readVlq(b, pos);
      pos = p1;
      tick += delta;
      final status = b[pos++];
      if (status == 0xFF) {
        final type = b[pos++];
        final (l, p2) = _readVlq(b, pos);
        pos = p2 + l;
        if (type == 0x2F) endSeen = true;
      } else if (status == 0x90) {
        on++;
        pos += 2;
      } else if (status == 0x80) {
        off++;
        pos += 2;
      } else if (status == 0xC0) {
        pos += 1;
      } else {
        fail('unexpected status byte $status');
      }
    }
    final expectedNotes = [for (final c in song.sections.first.chords) guitarNotesFor(c).length].reduce((a, b) => a + b);
    expect(on, expectedNotes);
    expect(off, expectedNotes);
    expect(endSeen, true);
    expect(pos, end);
    expect(tick, 16 * 480); // 4 chords x 4 beats
  });

  test('MIDI tempo is written (100 BPM = 600000 microseconds per beat)', () {
    final b = songToMidi(Song.starter());
    var found = false;
    for (var i = 0; i < b.length - 5; i++) {
      if (b[i] == 0xFF && b[i + 1] == 0x51 && b[i + 2] == 3 && b[i + 3] == 0x09 && b[i + 4] == 0x27 && b[i + 5] == 0xC0) {
        found = true;
      }
    }
    expect(found, true);
  });

  test('borrowed chords in C major', () {
    final cs = colorChords(0, false);
    final bVII = cs.firstWhere((c) => c.roman == 'bVII');
    expect(bVII.name, 'Bb');
    expect(bVII.group, groupBorrowedMinor);
    expect(cs.firstWhere((c) => c.roman == 'iv').name, 'Fm');
    final v5 = cs.firstWhere((c) => c.roman == 'V7/V');
    expect(v5.name, 'D7');
    expect(v5.group, groupSecondary);
    expect(cs.firstWhere((c) => c.roman == 'V7/vi').name, 'E7');
  });

  test('borrowed chords in A minor', () {
    final cs = colorChords(9, true);
    expect(cs.firstWhere((c) => c.roman == 'IV').name, 'D');
    expect(cs.firstWhere((c) => c.roman == 'V7').name, 'E7');
    expect(cs.firstWhere((c) => c.roman == 'V7/iv').name, 'A7');
    expect(cs.every((c) => c.why.isNotEmpty), true);
  });
}
