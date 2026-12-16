class Lesson {
  final String title;
  final String summary;
  final List<String> paragraphs;
  const Lesson(this.title, this.summary, this.paragraphs);
}

const lessons = [
  Lesson('1. The 12 notes', 'Semitones, whole tones, sharps and flats', [
    'Western music uses 12 notes: C, C#, D, D#, E, F, F#, G, G#, A, A#, B. After B it starts again with C, one octave higher.',
    'The distance from one note to the next is a semitone. On guitar, one fret is one semitone. Two semitones make a whole tone (two frets).',
    'The black piano keys are sharps (#) or flats (b). They are the same pitch with two names: C# and Db are one note. Which name you use depends on the key.',
    'There is no black key between E and F, or between B and C. Those pairs are only a semitone apart, and that is why the major scale has its uneven pattern.',
  ]),
  Lesson('2. Intervals', 'The distance between two notes', [
    'An interval is the distance between two notes, counted in semitones (frets): 1 = minor 2nd, 2 = major 2nd, 3 = minor 3rd, 4 = major 3rd, 5 = perfect 4th, 6 = tritone, 7 = perfect 5th, 8 = minor 6th, 9 = major 6th, 10 = minor 7th, 11 = major 7th, 12 = octave.',
    'Thirds decide the mood. A major third (4 semitones) sounds bright. A minor third (3 semitones) sounds dark. That one semitone is the difference between a major and a minor chord.',
    'On guitar, the next string up at the same fret is a perfect 4th (5 semitones), except from G to B, which is a major third (4 semitones). That is why chord shapes change when they cross the G and B strings.',
  ]),
  Lesson('3. The major scale and keys', 'W W H W W W H, and how to find any key', [
    'The major scale follows the pattern whole, whole, half, whole, whole, whole, half (W W H W W W H). Starting on C it gives C D E F G A B, using only the white keys.',
    'A key is a home note plus a scale. A song in C major mostly uses those seven notes, and C feels like "home".',
    'Use the same pattern from another note and you get another key. From G: G A B C D E F#, which has one sharp. The Theory tab shows any key, and the circle of fifths shows how many sharps or flats it has.',
    'Every major key has a relative minor that uses exactly the same notes. Start on the 6th note: in C major that is A. A natural minor is A B C D E F G, with the pattern W H W W H W W. That is why "C major or A minor?" is such a common question, and why the Key Finder looks at the first and last chords.',
  ]),
  Lesson('4. How chords are built', 'Stacking thirds', [
    'Take a root, skip a note, take the next, skip a note, take the next. That is 1-3-5, a triad. In C: C, E, G.',
    'The quality of the triad comes from its two thirds. Major = 1 3 5 (a major third then a minor third). Minor = 1 b3 5. Diminished = 1 b3 b5. Augmented = 1 3 #5.',
    'Add a seventh for richer chords: maj7 (1 3 5 7), dominant 7 (1 3 5 b7), m7 (1 b3 5 b7). Extensions 9, 11 and 13 are just the 2nd, 4th and 6th an octave higher.',
    'A chord symbol is a recipe. Cm7b5 means: C minor seventh, with the fifth lowered. Pick any chord in the Chord explainer tab to see its recipe note by note.',
  ]),
  Lesson('5. Chords in a key', 'Where I, ii, iii, IV, V, vi come from', [
    'Build a triad on each note of the scale, using only notes of the key. C major gives: C, Dm, Em, F, G, Am, Bdim.',
    'We number them with Roman numerals: I ii iii IV V vi vii°. Capitals are major chords, lowercase are minor, and ° is diminished. The numbers work in any key, so I-V-vi-IV is C G Am F in C and G D Em C in G.',
    'The chords have three jobs. Tonic (I, vi, iii) feels like home. Subdominant (IV, ii) moves away. Dominant (V, vii°) creates tension that wants to go back to I.',
  ]),
  Lesson('6. Why progressions work', 'Home, away, tension, home', [
    'Most progressions tell a small story: leave home, build tension, return. I-IV-V-I does exactly that. So does ii-V-I, the backbone of jazz.',
    'Famous patterns: I-V-vi-IV (most pop songs), I-IV-V (blues and early rock), vi-IV-I-V (anthems), and 12-bar blues built on I, IV and V.',
    'V to vi is called a deceptive cadence: your ear expects I but gets a surprise. The "What could come after..." panel in the Song tab uses these ideas to suggest next chords.',
  ]),
  Lesson('7. Borrowed chords and secondary dominants', 'Adding colour from outside the key', [
    'A borrowed chord comes from the parallel key (same starting note, other mode). In C major, borrowing from C minor gives Fm (iv), Ab (bVI) and Bb (bVII). They add a bittersweet or rock colour.',
    'A secondary dominant is a dominant 7th chord that points at a chord of the key other than I. In C major, D7 points at G (it is the V of V), and E7 points at Am (the V of vi).',
    'Both types are shown, with sound, on the Circle of fifths tab. Chords from outside the key are marked in the Song tab suggestions too.',
  ]),
  Lesson('8. Capo and transposing', 'Same song, different key', [
    'A capo clamps across the neck and raises every open string by that many frets. The shapes you play stay the same but sound higher: an Em shape with a capo on fret 2 sounds as F#m.',
    'Transposing means moving a whole song by the same number of semitones to another key, for example to suit a singer. In the Song tab menu, Transpose shifts every chord and the key.',
    'The Capo helper finds a capo position that turns difficult chords into easy open shapes, so the song sounds the same but is easier to play.',
  ]),
  Lesson('9. Reading the fretboard', 'Where the notes live', [
    'The strings are E A D G B E from low to high. Notes repeat every 12 frets, so fret 12 is the same note as the open string, one octave higher.',
    'Octave shapes: the same note appears two strings higher and two frets up (three frets if you cross the G and B strings). For example, G is on fret 3 of the low E string, and on fret 5 of the D string.',
    'The Scales tab draws any scale across the neck with the root marked. Playing a scale in several places and seeing the same shapes repeat is how the fretboard stops looking random.',
  ]),
];
