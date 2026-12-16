/// Pitch-class and note-spelling helpers. Pitch classes are ints 0..11 (C = 0).
const List<String> _letters = ['C', 'D', 'E', 'F', 'G', 'A', 'B'];
const List<int> _naturalPc = [0, 2, 4, 5, 7, 9, 11];
const List<String> _sharpNames = ['C', 'C#', 'D', 'D#', 'E', 'F', 'F#', 'G', 'G#', 'A', 'A#', 'B'];
const List<String> _flatNames = ['C', 'Db', 'D', 'Eb', 'E', 'F', 'Gb', 'G', 'Ab', 'A', 'Bb', 'B'];
const List<String> _majorTonics = ['C', 'Db', 'D', 'Eb', 'E', 'F', 'F#', 'G', 'Ab', 'A', 'Bb', 'B'];
const List<String> _minorTonics = ['C', 'C#', 'D', 'Eb', 'E', 'F', 'F#', 'G', 'G#', 'A', 'Bb', 'B'];

/// Wraps any integer into 0..11.
int pc(int n) => ((n % 12) + 12) % 12;

String sharpName(int p) => _sharpNames[pc(p)];
String flatName(int p) => _flatNames[pc(p)];

/// Conventional name for a key/chord root (Db major, C# minor, ...).
String tonicName(int p, {bool minor = false}) =>
    (minor ? _minorTonics : _majorTonics)[pc(p)];

/// Index (0 = C ... 6 = B) of a note name's letter.
int letterIndex(String noteName) => _letters.indexOf(noteName[0]);

/// Spells [pitchClass] using the given letter, e.g. spell(3, 2) -> "Eb",
/// spell(3, 1) -> "D#", spell(9, 6) -> "Bbb".
String spell(int pitchClass, int letterIdx) {
  final i = ((letterIdx % 7) + 7) % 7;
  var diff = pc(pitchClass) - _naturalPc[i];
  if (diff > 6) diff -= 12;
  if (diff < -6) diff += 12;
  final acc = diff == 0 ? '' : (diff > 0 ? '#' * diff : 'b' * (-diff));
  return '${_letters[i]}$acc';
}

/// Parses "C", "F#", "Bb" -> pitch class. Returns null if invalid.
int? parseNote(String s) {
  if (s.isEmpty) return null;
  final i = _letters.indexOf(s[0].toUpperCase());
  if (i < 0) return null;
  var p = _naturalPc[i];
  for (final c in s.substring(1).split('')) {
    if (c == '#') {
      p++;
    } else if (c == 'b') {
      p--;
    } else {
      return null;
    }
  }
  return pc(p);
}

/// Labels for the 12 root buttons.
const List<String> rootLabels = [
  'C', 'C#/Db', 'D', 'D#/Eb', 'E', 'F', 'F#/Gb', 'G', 'G#/Ab', 'A', 'A#/Bb', 'B'
];
