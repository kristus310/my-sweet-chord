import '../theory/chord.dart';
import '../theory/key.dart';
import '../theory/modulation.dart';
import '../theory/note.dart';

/// Scales that can be chosen as a song or section key.
const keyScales = [major, naturalMinor, dorian, phrygian, lydian, mixolydian, locrian, harmonicMinor, melodicMinor];

ScaleType scaleByName(String? name, {ScaleType fallback = major}) {
  if (name == null) return fallback;
  for (final s in allScales) {
    if (s.name == name) return s;
  }
  return fallback;
}

/// Root name spelled to suit the key: G# in E major, Ab in Db major, Bb in C.
String keyRootName(int rootPc, int tonic, ScaleType scale) {
  final names = spellScale(tonic, scale);
  if (scale.intervals.length == 7) {
    for (var i = 0; i < 7; i++) {
      if (pc(tonic + scale.intervals[i]) == rootPc) return names[i];
    }
  }
  if (names.any((n) => n.contains('b'))) return flatName(rootPc);
  if (names.any((n) => n.contains('#'))) return sharpName(rootPc);
  return tonicName(rootPc, minor: scale.isMinorish);
}

/// The key of a song or section, either chosen by the user or detected.
class SongKey {
  final int tonic;
  final ScaleType scale;
  final bool auto;
  const SongKey(this.tonic, this.scale, this.auto);

  bool get minor => scale.isMinorish;
  String get name => keyDisplayName(tonic, scale);
  String get short => '${tonicName(tonic, minor: minor)}${minor ? 'm' : ''}';
  Set<int> get pcs => {for (final i in scale.intervals) pc(tonic + i)};
}

/// One chord in a section: root, quality symbol (see chordQualities) and how
/// many beats it lasts.
class SongChord {
  final int root;
  final String symbol;
  final int beats;
  const SongChord(this.root, this.symbol, this.beats);

  ChordQuality get quality => qualityBySymbol(symbol) ?? chordQualities.first;
  String get name => '${tonicName(root, minor: quality.isMinorish)}${quality.symbol}';

  /// Name spelled for a key (G# major in E major, not Ab).
  String nameIn(SongKey key) => '${keyRootName(root, key.tonic, key.scale)}${quality.symbol}';

  /// True if the chord uses notes outside the key (borrowed or chromatic).
  /// In minor keys the raised 7th (harmonic minor) is treated as normal.
  bool isOutOfKey(SongKey key) {
    final allowed = {...key.pcs, if (key.scale == naturalMinor) pc(key.tonic + 11)};
    return !allowed.containsAll(quality.intervals.map((i) => pc(root + i)));
  }

  SongChord transposed(int semitones) => SongChord(pc(root + semitones), symbol, beats);

  Map<String, dynamic> toJson() => {'root': root, 'q': symbol, 'beats': beats};

  factory SongChord.fromJson(Map<String, dynamic> j) => SongChord(
        pc(((j['root'] as num?) ?? 0).toInt()),
        (j['q'] as String?) ?? '',
        ((j['beats'] as num?) ?? 4).toInt().clamp(1, 16).toInt(),
      );
}

class SongSection {
  String name;
  List<SongChord> chords;
  String lyrics;
  int repeats;

  /// Key change: when set, this section is in its own key.
  int? keyTonic;
  String? keyScale;

  SongSection({
    required this.name,
    List<SongChord>? chords,
    this.lyrics = '',
    this.repeats = 1,
    this.keyTonic,
    this.keyScale,
  }) : chords = chords == null ? [] : List.of(chords);

  SongSection copy() => SongSection(
        name: name,
        chords: List.of(chords),
        lyrics: lyrics,
        repeats: repeats,
        keyTonic: keyTonic,
        keyScale: keyScale,
      );

  /// Moves the chord at [index] left (-1) or right (+1).
  void moveChord(int index, int delta) {
    final to = index + delta;
    if (index < 0 || index >= chords.length || to < 0 || to >= chords.length) return;
    chords.insert(to, chords.removeAt(index));
  }

  void duplicateChord(int index) {
    if (index < 0 || index >= chords.length) return;
    chords.insert(index + 1, chords[index]);
  }

  void insertChords(int index, List<SongChord> list) {
    chords.insertAll(index.clamp(0, chords.length).toInt(), list);
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'lyrics': lyrics,
        'repeats': repeats,
        'keyTonic': keyTonic,
        'keyScale': keyScale,
        'chords': [for (final c in chords) c.toJson()],
      };

  factory SongSection.fromJson(Map<String, dynamic> j) => SongSection(
        name: (j['name'] as String?) ?? 'Section',
        lyrics: (j['lyrics'] as String?) ?? '',
        repeats: ((j['repeats'] as num?) ?? 1).toInt().clamp(1, 16).toInt(),
        keyTonic: (j['keyTonic'] as num?)?.toInt(),
        keyScale: j['keyScale'] as String?,
        chords: [
          for (final c in (j['chords'] as List? ?? const [])) SongChord.fromJson(Map<String, dynamic>.from(c as Map))
        ],
      );
}

class Song {
  String id;
  String title;
  int bpm;
  int beatsPerBar;
  int capo;
  int? keyTonic; // null = detect automatically
  bool keyMinor;
  String? keyScale; // scale name for modes; null = major/minor from keyMinor
  List<SongSection> sections;

  Song({
    required this.id,
    this.title = 'Untitled song',
    this.bpm = 100,
    this.beatsPerBar = 4,
    this.capo = 0,
    this.keyTonic,
    this.keyMinor = false,
    this.keyScale,
    List<SongSection>? sections,
  }) : sections = sections == null ? [] : List.of(sections);

  static String _newId() => DateTime.now().millisecondsSinceEpoch.toString();

  /// Empty song with one empty Verse.
  factory Song.blank() => Song(id: _newId(), sections: [SongSection(name: 'Verse')]);

  /// The song shown on first launch: a classic progression to play with.
  factory Song.starter() => Song(
        id: _newId(),
        title: 'My first song',
        sections: [
          SongSection(name: 'Verse', chords: const [
            SongChord(0, '', 4),
            SongChord(9, 'm', 4),
            SongChord(5, '', 4),
            SongChord(7, '', 4),
          ]),
        ],
      );

  List<ChordInput> get allChords => [
        for (final s in sections)
          for (final c in s.chords) ChordInput(c.root, c.quality)
      ];

  /// The song-level key: chosen by the user, or detected from all chords.
  SongKey get key {
    if (keyTonic != null) {
      return SongKey(keyTonic!, scaleByName(keyScale, fallback: keyMinor ? naturalMinor : major), false);
    }
    final chords = allChords;
    if (chords.isEmpty) return const SongKey(0, major, true);
    final best = findKeys(chords).first;
    return SongKey(best.tonic, best.minor ? naturalMinor : major, true);
  }

  /// The key in force for a section (its own, if it has a key change).
  SongKey keyFor(SongSection s) {
    if (s.keyTonic != null) {
      return SongKey(s.keyTonic!, scaleByName(s.keyScale), false);
    }
    return key;
  }

  /// Moves every chord (and every chosen key) by [semitones]. Edits in place.
  void transpose(int semitones) {
    for (final s in sections) {
      s.chords = [for (final c in s.chords) c.transposed(semitones)];
      if (s.keyTonic != null) s.keyTonic = pc(s.keyTonic! + semitones);
    }
    if (keyTonic != null) keyTonic = pc(keyTonic! + semitones);
  }

  Map<String, dynamic> toJson() => {
        'version': 2,
        'id': id,
        'title': title,
        'bpm': bpm,
        'beatsPerBar': beatsPerBar,
        'capo': capo,
        'keyTonic': keyTonic,
        'keyMinor': keyMinor,
        'keyScale': keyScale,
        'sections': [for (final s in sections) s.toJson()],
      };

  factory Song.fromJson(Map<String, dynamic> j) => Song(
        id: (j['id'] as String?) ?? _newId(),
        title: (j['title'] as String?) ?? 'Untitled song',
        bpm: ((j['bpm'] as num?) ?? 100).toInt().clamp(30, 300).toInt(),
        beatsPerBar: ((j['beatsPerBar'] as num?) ?? 4).toInt().clamp(1, 12).toInt(),
        capo: ((j['capo'] as num?) ?? 0).toInt().clamp(0, 12).toInt(),
        keyTonic: (j['keyTonic'] as num?)?.toInt(),
        keyMinor: (j['keyMinor'] as bool?) ?? false,
        keyScale: j['keyScale'] as String?,
        sections: [
          for (final s in (j['sections'] as List? ?? const [])) SongSection.fromJson(Map<String, dynamic>.from(s as Map))
        ],
      );

  String _sectionTitle(SongSection s) => '${s.name}${s.repeats > 1 ? ' x${s.repeats}' : ''}';

  /// ChordPro text, readable by most chord-sheet apps.
  String toChordPro() {
    final k = key;
    final b = StringBuffer()
      ..writeln('{title: $title}')
      ..writeln('{key: ${k.short}}')
      ..writeln('{tempo: $bpm}')
      ..writeln('{time: $beatsPerBar/4}');
    if (capo > 0) b.writeln('{capo: $capo}');
    for (final s in sections) {
      final sk = keyFor(s);
      b
        ..writeln()
        ..writeln('{comment: ${_sectionTitle(s)}}');
      if (s.keyTonic != null) b.writeln('{key: ${sk.short}}');
      b.writeln(s.chords.map((c) => '[${c.nameIn(sk)}]').join(' '));
      if (s.lyrics.trim().isNotEmpty) b.writeln(s.lyrics.trimRight());
    }
    return b.toString();
  }

  /// Simple plain-text chord sheet.
  String toPlainText() {
    final k = key;
    final b = StringBuffer()
      ..writeln(title)
      ..writeln('Key: ${k.name}  |  $bpm BPM  |  $beatsPerBar/4${capo > 0 ? '  |  Capo $capo' : ''}');
    for (final s in sections) {
      final sk = keyFor(s);
      b
        ..writeln()
        ..writeln('[${_sectionTitle(s)}]${s.keyTonic != null ? '  (key of ${sk.name})' : ''}')
        ..writeln(s.chords.map((c) => c.nameIn(sk)).join('   '));
      if (s.lyrics.trim().isNotEmpty) b.writeln(s.lyrics.trimRight());
    }
    return b.toString();
  }
}
