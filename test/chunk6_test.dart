import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:my_sweet_chord/song/midi_export.dart';
import 'package:my_sweet_chord/song/pdf_export.dart';
import 'package:my_sweet_chord/song/song.dart';
import 'package:my_sweet_chord/theory/chord.dart';
import 'package:my_sweet_chord/theory/key.dart';
import 'package:my_sweet_chord/theory/modulation.dart';
import 'package:my_sweet_chord/theory/voicing.dart';

ChordInput ci(String s) => ChordInput.parse(s)!;

int totalTicks(Uint8List b) {
  var pos = 22;
  var tick = 0;
  (int, int) vlqAt(int p) {
    var v = 0;
    while (true) {
      final x = b[p++];
      v = (v << 7) | (x & 0x7F);
      if ((x & 0x80) == 0) break;
    }
    return (v, p);
  }

  while (pos < b.length) {
    final (d, p1) = vlqAt(pos);
    pos = p1;
    tick += d;
    final status = b[pos++];
    if (status == 0xFF) {
      final type = b[pos++];
      final (l, p2) = vlqAt(pos);
      pos = p2 + l;
      if (type == 0x2F) break;
    } else if (status == 0x90 || status == 0x80) {
      pos += 2;
    } else if (status == 0xC0) {
      pos += 1;
    }
  }
  return tick;
}

void main() {
  test('no two chord types share the same notes', () {
    final seen = <String, String>{};
    for (final q in chordQualities) {
      final key = (q.intervals.toList()..sort()).join(',');
      expect(seen.containsKey(key), false, reason: '${q.symbol} duplicates ${seen[key]}');
      seen[key] = q.symbol;
    }
    expect(chordQualities.length >= 50, true);
  });

  test('chord over a bass note outside the chord (polychord / slash)', () {
    expect(identifyChord({0, 4, 7, 2}, bass: 2).map((m) => m.name), contains('C/D'));
    expect(identifyChord({5, 9, 0, 7}, bass: 7).map((m) => m.name), contains('F/G'));
  });

  test('rootless voicings are recognised', () {
    // E G Bb D played without the C
    expect(identifyChord({4, 7, 10, 2}).map((m) => m.name), contains('C9(no root)'));
  });

  test('ordinary chords still rank first', () {
    expect(identifyChord({0, 4, 7}, bass: 0).first.name, 'C');
    expect(identifyChord({9, 0, 4, 7}, bass: 9).first.name, 'Am7');
  });

  test('key finder with modes', () {
    final dorian = findKeys([ci('Am'), ci('D'), ci('Am'), ci('D')], includeModes: true);
    expect(dorian.take(3).map((k) => k.name), contains('A dorian'));
    expect(findKeys([ci('C'), ci('Am'), ci('F'), ci('G')], includeModes: true).first.name, 'C major');
    expect(findKeys([ci('Am'), ci('Dm'), ci('E7'), ci('Am')], includeModes: true).first.name, 'A minor');
    // without the option, results are unchanged
    expect(findKeys([ci('Am'), ci('D'), ci('Am'), ci('D')]).every((k) => k.scale == null), true);
  });

  test('voicings with muted gaps are opt-in', () {
    bool hasGap(Voicing v) {
      final f = v.frets;
      final first = f.indexWhere((x) => x != null);
      final last = f.lastIndexWhere((x) => x != null);
      return f.sublist(first, last + 1).contains(null);
    }

    final q = qualityBySymbol('maj7')!;
    expect(generateVoicings(root: 0, quality: q, limit: 5000).any(hasGap), false);
    expect(generateVoicings(root: 0, quality: q, allowGaps: true, limit: 5000).any(hasGap), true);
  });

  test('chord names are spelled for the key', () {
    const e = SongKey(4, major, false);
    const db = SongKey(1, major, false);
    const c = SongKey(0, major, false);
    const am = SongKey(9, naturalMinor, false);
    expect(const SongChord(8, '', 4).nameIn(e), 'G#');
    expect(const SongChord(8, '', 4).nameIn(db), 'Ab');
    expect(const SongChord(6, '', 4).nameIn(db), 'Gb');
    expect(const SongChord(10, '', 4).nameIn(c), 'Bb');
    expect(const SongChord(6, 'dim', 4).nameIn(c), 'F#dim');
    expect(const SongChord(8, 'dim', 4).nameIn(am), 'G#dim');
  });

  test('out-of-key chords are detected, but can still be used', () {
    const c = SongKey(0, major, false);
    const am = SongKey(9, naturalMinor, false);
    expect(const SongChord(10, '', 4).isOutOfKey(c), true); // Bb
    expect(const SongChord(7, '', 4).isOutOfKey(c), false); // G
    expect(const SongChord(4, '7', 4).isOutOfKey(c), true); // E7
    expect(const SongChord(4, '', 4).isOutOfKey(am), false); // E major in A minor
    expect(const SongChord(2, '', 4).isOutOfKey(am), true); // D major in A minor
  });

  test('key change ideas and pivot chords', () {
    final ideas = modulationIdeas(0, major);
    final rel = ideas.firstWhere((i) => i.title == 'Relative minor');
    expect(rel.keyName, 'A minor');
    expect(rel.why, contains('Shares 7 of 7'));
    final fifth = ideas.firstWhere((i) => i.title == 'Up a fifth');
    expect(fifth.keyName, 'G major');
    expect(fifth.why, contains('Shares 6 of 7'));
    final pivots = pivotChords(0, major, 7, major).map((p) => p.name).toSet();
    expect(pivots, {'C', 'G', 'Am', 'Em'});
    expect(keyDisplayName(9, naturalMinor), 'A minor');
    expect(keyDisplayName(2, dorian), 'D dorian');
  });

  test('editing chords inside a section', () {
    final s = SongSection(name: 'V', chords: const [SongChord(0, '', 4), SongChord(5, '', 4), SongChord(7, '', 4)]);
    List<String> names() => s.chords.map((c) => c.name).toList();
    s.moveChord(0, 1);
    expect(names(), ['F', 'C', 'G']);
    s.moveChord(0, -1); // already first: no change
    expect(names(), ['F', 'C', 'G']);
    s.duplicateChord(1);
    expect(names(), ['F', 'C', 'C', 'G']);
    s.insertChords(1, const [SongChord(9, 'm', 4)]);
    expect(names(), ['F', 'Am', 'C', 'C', 'G']);
    s.moveChord(4, 1); // already last: no change
    expect(names(), ['F', 'Am', 'C', 'C', 'G']);
  });

  Song songWithKeyChange() {
    final song = Song.starter();
    song.sections.add(SongSection(
      name: 'Chorus',
      chords: const [SongChord(7, '', 4), SongChord(2, '', 4)],
      repeats: 2,
      keyTonic: 7,
      keyScale: 'Major',
    ));
    return song;
  }

  test('repeats and key changes survive saving', () {
    final copy = Song.fromJson(jsonDecode(jsonEncode(songWithKeyChange().toJson())) as Map<String, dynamic>);
    expect(copy.sections[1].repeats, 2);
    expect(copy.keyFor(copy.sections[1]).name, 'G major');
    expect(copy.keyFor(copy.sections[0]).name, 'C major');
  });

  test('older song files still load', () {
    final s = Song.fromJson({
      'id': 'x',
      'keyTonic': 9,
      'keyMinor': true,
      'sections': [
        {'name': 'Verse', 'chords': [{'root': 9, 'q': 'm', 'beats': 4}]}
      ],
    });
    expect(s.key.name, 'A minor');
    expect(s.sections.first.repeats, 1);
    expect(s.sections.first.keyTonic, null);
  });

  test('exports show repeats and key changes', () {
    final song = songWithKeyChange();
    final pro = song.toChordPro();
    expect(pro, contains('{comment: Chorus x2}'));
    expect(pro, contains('{key: G}'));
    expect(pro, contains('[G] [D]'));
    final txt = song.toPlainText();
    expect(txt, contains('[Chorus x2]  (key of G major)'));
  });

  test('transposing moves section keys too', () {
    final song = songWithKeyChange();
    song.transpose(2);
    expect(song.sections[1].keyTonic, 9);
    expect(song.sections[1].chords.map((c) => c.name).toList(), ['A', 'E']);
  });

  test('MIDI export plays repeated sections', () {
    final song = Song.starter();
    expect(totalTicks(songToMidi(song)), 16 * 480);
    song.sections.first.repeats = 2;
    expect(totalTicks(songToMidi(song)), 32 * 480);
  });

  test('PDF export produces a PDF, even with non-Latin lyrics', () async {
    final song = songWithKeyChange();
    song.sections.first.lyrics = 'Hello wörld, привет, 你好';
    final bytes = await songToPdf(song);
    expect(String.fromCharCodes(bytes.sublist(0, 5)), '%PDF-');
    expect(bytes.length > 500, true);
  });
}
