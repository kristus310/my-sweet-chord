import 'chord.dart';
import 'note.dart';

/// Open-string MIDI notes, lowest string first.
class Tuning {
  final String name;
  final List<int> midi;
  const Tuning(this.name, this.midi);

  static const standard = Tuning('Standard (EADGBE)', [40, 45, 50, 55, 59, 64]);
  static const dropD = Tuning('Drop D', [38, 45, 50, 55, 59, 64]);
  static const halfStepDown = Tuning('Half step down', [39, 44, 49, 54, 58, 63]);
  static const fullStepDown = Tuning('Full step down', [38, 43, 48, 53, 57, 62]);
  static const dadgad = Tuning('DADGAD', [38, 45, 50, 55, 57, 62]);
  static const openG = Tuning('Open G (DGDGBD)', [38, 43, 50, 55, 59, 62]);
  static const openD = Tuning('Open D (DADF#AD)', [38, 45, 50, 54, 57, 62]);
  static const openE = Tuning('Open E (EBEG#BE)', [40, 47, 52, 56, 59, 64]);

  static const all = [standard, dropD, halfStepDown, fullStepDown, dadgad, openG, openD, openE];
}

/// One chord shape on the neck. [frets] has one entry per string, lowest first:
/// null = muted, 0 = open (or at the capo), n = n frets above the capo.
class Fingering {
  final Tuning tuning;
  final int capo;
  final List<int?> frets;
  const Fingering({required this.tuning, required this.frets, this.capo = 0});

  /// Sounding MIDI notes, lowest string first, muted strings skipped.
  List<int> get midiNotes => [
        for (var i = 0; i < frets.length; i++)
          if (frets[i] != null) tuning.midi[i] + capo + frets[i]!
      ];

  Set<int> get pitchClasses => midiNotes.map(pc).toSet();

  int? get bassPc {
    final n = midiNotes;
    if (n.isEmpty) return null;
    return pc(n.reduce((a, b) => a < b ? a : b));
  }

  List<ChordMatch> identify() => identifyChord(pitchClasses, bass: bassPc);
}
