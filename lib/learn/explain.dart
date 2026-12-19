import '../theory/chord.dart';
import '../theory/note.dart';

class ToneInfo {
  final String note;
  final String degree;
  final String intervalName;
  final int semitones;
  const ToneInfo(this.note, this.degree, this.intervalName, this.semitones);
}

class ChordExplanation {
  final ChordMatch match;
  final List<ToneInfo> tones;
  final String why;
  final String character;
  const ChordExplanation(this.match, this.tones, this.why, this.character);

  String get formula => tones.map((t) => t.degree).join('  ');
  String get notes => tones.map((t) => t.note).join('  ');
}

const Map<String, String> _intervalNames = {
  '1': 'root (unison)',
  'b9': 'minor ninth',
  '2': 'major second',
  '9': 'major ninth',
  '#9': 'augmented ninth',
  'b3': 'minor third',
  '3': 'major third',
  '4': 'perfect fourth',
  '11': 'perfect eleventh',
  'b5': 'diminished fifth',
  '#11': 'augmented eleventh',
  '5': 'perfect fifth',
  '#5': 'augmented fifth',
  'b13': 'minor thirteenth',
  '6': 'major sixth',
  '13': 'major thirteenth',
  'bb7': 'diminished seventh',
  'b7': 'minor seventh',
  '7': 'major seventh',
};

/// [why the name is what it is, how it sounds] for each chord symbol.
const Map<String, List<String>> _info = {
  '': ['No symbol means major: a major third (3) and a perfect fifth (5) on top of the root.', 'Bright, stable and happy. The default sound of "home".'],
  'm': ['"m" means minor: the third is lowered to a minor third (b3).', 'Darker, sadder and more inward than major.'],
  '5': ['"5" means a power chord: only the root and the fifth, with no third at all.', 'Neither major nor minor: big and neutral. The backbone of rock and metal.'],
  'dim': ['"dim" means diminished: a minor third (b3) and a lowered fifth (b5), two minor thirds stacked.', 'Tense and unstable. It wants to resolve, and often connects two other chords.'],
  'aug': ['"aug" means augmented: a major third (3) and a raised fifth (#5), two major thirds stacked.', 'Dreamy, unresolved and floating. It often leads up a step.'],
  'sus2': ['"sus2" means suspended 2nd: the third is swapped for the 2nd.', 'Open and airy, neither major nor minor. Very common in indie and pop.'],
  'sus4': ['"sus4" means suspended 4th: the third is swapped for the 4th.', 'Hanging and expectant. It usually resolves to the major or minor chord.'],
  '6': ['"6" adds a major sixth (6) to a major triad.', 'Warm, sweet and a bit vintage. Often used as a gentle home chord.'],
  'm6': ['"m6" adds a major sixth (6) to a minor triad.', 'Moody, film-noir. Common in jazz and bossa nova.'],
  '7': ['A plain "7" means dominant seventh: a major triad plus a minor seventh (b7).', 'Bluesy and tense. It pulls towards the chord a fifth below: G7 wants to go to C.'],
  'maj7': ['"maj7" is a major triad plus a major seventh (7), which sits one semitone below the root.', 'Lush, dreamy and relaxed, with no urgency.'],
  'm7': ['"m7" is a minor triad plus a minor seventh (b7).', 'Mellow and smooth. The workhorse of soul, funk and jazz.'],
  'mMaj7': ['"mMaj7" is a minor triad plus a major seventh (7).', 'Mysterious and cinematic: the "spy movie" chord.'],
  'dim7': ['"dim7" is a diminished triad plus a diminished seventh (bb7): minor thirds stacked all the way up.', 'Very tense and perfectly symmetrical, so any of its notes can act as the root.'],
  'm7b5': ['"m7b5" is a minor seventh chord with a lowered fifth (b5). It is also called half-diminished.', 'Dark but soft. It is the ii chord in a minor key, leading to V7.'],
  'aug7': ['"aug7" is an augmented triad plus a minor seventh (b7).', 'A restless dominant chord with extra tension.'],
  'maj7#5': ['"maj7#5" is a major seventh chord with a raised fifth (#5).', 'Shimmering and unusual. Found in modern jazz.'],
  '7b5': ['"7b5" is a dominant seventh with a lowered fifth (b5).', 'An edgy dominant: the tritone is exposed.'],
  '7sus4': ['"7sus4" is a sus4 chord plus a minor seventh (b7).', 'A soft, open dominant sound, neither major nor minor.'],
  'add9': ['"add9" is a major triad plus the 9th (the 2nd an octave up), with no seventh.', 'Bright, open and modern. A classic acoustic-pop colour.'],
  'madd9': ['"madd9" is a minor triad plus the 9th, with no seventh.', 'Wistful and cinematic.'],
  '6/9': ['"6/9" is a major triad plus the 6th and the 9th.', 'Sophisticated and resolved. A stable jazz "home" chord.'],
  '9': ['"9" is a dominant seventh plus the 9th.', 'Funky and rich: the dominant with extra colour.'],
  'maj9': ['"maj9" is a major seventh chord plus the 9th.', 'Silky and spacious. A neo-soul favourite.'],
  'm9': ['"m9" is a minor seventh chord plus the 9th.', 'Smooth and warm. Late-night R&B and jazz.'],
  '11': ['"11" is a dominant 9th plus the 11th (the 4th an octave up). The 11th clashes with the major third, so guitarists often leave one of them out.', 'Dense and open.'],
  'm11': ['"m11" is a minor 9th chord plus the 11th.', 'Spacious, modal and floaty.'],
  '13': ['"13" is a dominant seventh plus the 9th and the 13th (the 6th an octave up). The 11th is usually skipped because it clashes.', 'A big, jazzy dominant colour.'],
  'maj13': ['"maj13" is a major 9th chord plus the 13th.', 'Lush and open, with a long, shimmering sound.'],
  'm13': ['"m13" is a minor 9th chord plus the 13th.', 'Rich and smooth. Common in jazz-funk.'],
  '7b9': ['"7b9" is a dominant seventh plus a flat 9th (b9).', 'Dark and dramatic. Often resolves to a minor chord.'],
  '7#9': ['"7#9" is a dominant seventh plus a sharp 9th (#9). Known as the "Hendrix chord".', 'Gritty and bluesy: the #9 sounds like a minor third and a major third at once.'],
  '7#11': ['"7#11" is a dominant seventh plus a sharp 11th (#11).', 'Bright "lydian dominant" colour. Unresolved but pleasant.'],
  'maj7#11': ['"maj7#11" is a major seventh chord plus a sharp 11th (#11).', 'Dreamy and floating, the lydian sound.'],
  '9sus4': ['"9sus4" is a dominant 9th chord with the third swapped for the 4th.', 'Open and modern. Very popular in gospel and pop.'],
  'add11': ['"add11" is a major triad plus the 11th (the 4th an octave up), with no seventh and no 9th.', 'Open and suspended-sounding but still major. The 4th rubs against the third, so it is often voiced widely.'],
  'madd11': ['"madd11" is a minor triad plus the 11th.', 'Dark and spacious. The 11th sits comfortably over a minor third.'],
  'maj7b5': ['"maj7b5" is a major seventh chord with a lowered fifth (b5).', 'A floating, lydian-flavoured major seventh.'],
  'm7#5': ['"m7#5" is a minor seventh chord with a raised fifth (#5, which is the same note as b6).', 'Dark and unsettled, leaning towards the b6.'],
  'mMaj9': ['"mMaj9" is a minor-major seventh chord plus the 9th.', 'Mysterious and sophisticated, the extended "film noir" chord.'],
  'm6/9': ['"m6/9" is a minor triad plus the 6th and the 9th.', 'Smooth, moody and unresolved. A jazz minor home chord.'],
  'm9b5': ['"m9b5" is a half-diminished seventh chord plus the 9th.', 'Dark but silky: the ii chord of a minor key with extra colour.'],
  'maj7sus4': ['"maj7sus4" is a major seventh chord with the third swapped for the 4th.', 'Floating and bright. It resolves nicely to maj7.'],
  'sus4add9': ['"sus4add9" is a sus4 chord with the 9th added and no seventh.', 'Open, modern and ambiguous.'],
  'maj9#11': ['"maj9#11" is a major 9th chord plus a sharp 11th (#11).', 'Dreamy, lydian and lush.'],
  '9b5': ['"9b5" is a dominant 9th chord with a lowered fifth (b5).', 'An edgy dominant with a whole-tone flavour.'],
  '9#5': ['"9#5" is a dominant 9th chord with a raised fifth (#5).', 'A restless whole-tone dominant.'],
  '7#5#9': ['"7#5#9" is a dominant seventh with a raised fifth and a sharp 9th.', 'Altered dominant: maximum tension, loved in jazz and funk.'],
  '7#5b9': ['"7#5b9" is a dominant seventh with a raised fifth and a flat 9th.', 'Altered dominant: dark tension that resolves strongly.'],
  '7b5b9': ['"7b5b9" is a dominant seventh with a lowered fifth and a flat 9th.', 'Altered dominant, very dissonant until it resolves.'],
  '13b9': ['"13b9" is a dominant 13th chord with a flat 9th (b9).', 'A dark, rich dominant that often resolves to a minor chord.'],
  'dimMaj7': ['"dimMaj7" is a diminished triad plus a major seventh.', 'Very tense and rare. A passing colour.'],
  '6sus4': ['"6sus4" is a sus4 chord plus the major sixth.', 'Soft and open: a gentle suspended sound.'],
  'm7b9': ['"m7b9" is a minor seventh chord plus a flat 9th (b9).', 'Dark and phrygian: a Spanish or flamenco colour.'],
  '(b5)': ['"(b5)" is a major triad with a lowered fifth (b5).', 'Tense and a little strange: a major chord leaning sideways. Rare, but it is a real chord.'],
  'add#11': ['"add#11" is a major triad plus a sharp 11th (#11), with no seventh and no 9th.', 'Bright, floating and lydian-flavoured.'],
  'sus2#5': ['"sus2#5" is a sus2 chord with a raised fifth (#5, the same note as b6). It is also written sus2b6 or aug(sus2).', 'Open but unsettled.'],
  'mb6': ['"mb6" is a minor triad plus a lowered sixth (b6, the same note as #5).', 'Brooding and unresolved. Common as a passing chord.'],
};

String intervalNameFor(String degree) => _intervalNames[degree] ?? degree;

/// Breaks a chord down: spelled notes, the interval each one makes with the
/// root, and plain-language reasons for its name and sound.
ChordExplanation explainChord(int root, ChordQuality q) {
  final match = ChordMatch(
    root: root,
    bass: root,
    quality: q,
    omitsFifth: false,
    score: 0,
    pitchClasses: {for (final i in q.intervals) pc(root + i)},
  );
  final tones = [
    for (final t in match.tones)
      () {
        final rel = pc(t.pc - root);
        final n = int.parse(t.degree.replaceAll(RegExp(r'[^0-9]'), ''));
        return ToneInfo(t.note, t.degree, intervalNameFor(t.degree), rel + (n >= 9 ? 12 : 0));
      }()
  ];
  final info = _info[q.symbol] ?? ['The name tells you which notes are added to the root.', ''];
  return ChordExplanation(match, tones, info[0], info[1]);
}

bool hasExplanation(String symbol) => _info.containsKey(symbol);
