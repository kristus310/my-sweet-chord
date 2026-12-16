import 'package:material_ui/material_ui.dart';

import '../../theory/note.dart';

/// A piano keyboard that highlights the notes in [labels] (pitch class ->
/// text). Tap a key to get its MIDI number through [onKey].
class PianoView extends StatelessWidget {
  final Map<int, String> labels;
  final int rootPc;
  final int startMidi;
  final int endMidi;
  final void Function(int midi)? onKey;
  final double keyWidth;
  final double height;

  const PianoView({
    super.key,
    required this.labels,
    required this.rootPc,
    this.startMidi = 48,
    this.endMidi = 72,
    this.onKey,
    this.keyWidth = 40,
    this.height = 160,
  });

  static const _whitePcs = {0, 2, 4, 5, 7, 9, 11};

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final whites = [for (var m = startMidi; m <= endMidi; m++) if (_whitePcs.contains(pc(m))) m];
    final blackW = keyWidth * 0.6;
    final blackH = height * 0.6;

    Widget key(int midi, {required bool black}) {
      final p = pc(midi);
      final label = labels[p];
      final isRoot = p == rootPc && label != null;
      final Color bg;
      final Color fg;
      if (label == null) {
        bg = black ? Colors.black87 : Colors.white;
        fg = black ? Colors.white : Colors.black87;
      } else if (isRoot) {
        bg = cs.primary;
        fg = cs.onPrimary;
      } else {
        bg = black ? cs.secondary : cs.secondaryContainer;
        fg = black ? cs.onSecondary : cs.onSecondaryContainer;
      }
      return GestureDetector(
        onTap: onKey == null ? null : () => onKey!(midi),
        child: Container(
          width: black ? blackW : keyWidth,
          height: black ? blackH : height,
          alignment: Alignment.bottomCenter,
          padding: const EdgeInsets.only(bottom: 6),
          decoration: BoxDecoration(
            color: bg,
            border: Border.all(color: Colors.black54, width: 1),
            borderRadius: const BorderRadius.vertical(bottom: Radius.circular(5)),
          ),
          child: label == null
              ? null
              : Text(label, style: TextStyle(color: fg, fontWeight: FontWeight.bold, fontSize: label.length > 2 ? 9 : 11)),
        ),
      );
    }

    return SizedBox(
      width: whites.length * keyWidth,
      height: height,
      child: Stack(children: [
        Row(children: [for (final m in whites) key(m, black: false)]),
        for (var i = 0; i < whites.length; i++)
          if (!{4, 11}.contains(pc(whites[i])) && whites[i] + 1 <= endMidi)
            Positioned(left: (i + 1) * keyWidth - blackW / 2, top: 0, child: key(whites[i] + 1, black: true)),
      ]),
    );
  }
}
