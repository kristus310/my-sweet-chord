import 'package:material_ui/material_ui.dart';

import '../theory/caged.dart';
import '../theory/key.dart';
import '../theory/note.dart';
import '../theory/tuning.dart';
import '../theory/voicing.dart';
import 'audio_helpers.dart';
import 'widgets/chord_diagram.dart';
import 'widgets/fretboard_view.dart';

const _shapeColors = <String, Color>{
  'C': Color(0xFFE53935),
  'A': Color(0xFFFB8C00),
  'G': Color(0xFF43A047),
  'E': Color(0xFF1E88E5),
  'D': Color(0xFF8E24AA),
};

/// The CAGED system: five open chord shapes that slide up the neck, so one
/// major chord can be played in five places that link together.
class CagedScreen extends StatefulWidget {
  const CagedScreen({super.key});

  @override
  State<CagedScreen> createState() => _CagedScreenState();
}

class _CagedScreenState extends State<CagedScreen> {
  int _root = 0;
  int _fretCount = 15;
  final Set<String> _shown = {'C', 'A', 'G', 'E', 'D'};

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final all = cagedPlacements(_root, fretCount: _fretCount);
    final placements = [for (final p in all) if (_shown.contains(p.shape)) p];
    final names = spellScale(_root, major);
    final labels = <int, String>{
      for (var i = 0; i < 7; i++) pc(_root + major.intervals[i]): names[i],
    };
    final marks = <int, Color>{};
    for (final p in placements) {
      for (var s = 0; s < p.frets.length; s++) {
        final f = p.frets[s];
        if (f != null) marks[s * 100 + f] = _shapeColors[p.shape]!;
      }
    }
    final rootName = tonicName(_root);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Wrap(spacing: 8, runSpacing: 4, children: [
          for (var i = 0; i < 12; i++)
            ChoiceChip(
              label: Text(rootLabels[i]),
              selected: _root == i,
              onSelected: (_) => setState(() => _root = i),
            ),
        ]),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
          for (final shape in cagedShapes)
            FilterChip(
              avatar: CircleAvatar(backgroundColor: _shapeColors[shape.name], radius: 8),
              label: Text('${shape.name} shape'),
              selected: _shown.contains(shape.name),
              onSelected: (v) => setState(() => v ? _shown.add(shape.name) : _shown.remove(shape.name)),
            ),
          Row(mainAxisSize: MainAxisSize.min, children: [
            const Text('Frets '),
            DropdownButton<int>(
              value: _fretCount,
              items: [for (final n in [12, 15, 19, 24]) DropdownMenuItem(value: n, child: Text('$n'))],
              onChanged: (n) => setState(() => _fretCount = n!),
            ),
          ]),
        ]),
        const SizedBox(height: 12),
        Text('$rootName major, all over the neck', style: tt.headlineSmall),
        const SizedBox(height: 4),
        Text(
          'CAGED is the set of five open chord shapes C, A, G, E and D. Each one can slide up the neck (with a barre) '
          'to play any major chord, and together they link up end to end across the whole fretboard. '
          'The coloured dots are the chord shapes, the ringed dot is the root, and the small grey dots are the rest '
          'of the $rootName major scale. Standard tuning only. Tap a card to hear a shape.',
          style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
        ),
        const SizedBox(height: 12),
        FretboardView(
          tuning: Tuning.standard,
          labels: labels,
          rootPc: _root,
          fretCount: _fretCount,
          marks: marks,
          dimScale: true,
          onNote: (m) => playMidi(context, [m], strumMs: 0),
        ),
        const SizedBox(height: 16),
        Wrap(spacing: 12, runSpacing: 12, children: [
          for (final p in placements) _card(p, cs),
        ]),
        if (placements.isEmpty)
          Text('Pick at least one shape above.', style: TextStyle(color: cs.onSurfaceVariant)),
      ],
    );
  }

  Widget _card(CagedPlacement p, ColorScheme cs) {
    final fing = analyzeShape(p.frets);
    final pos = p.lowFret == 0 ? 'open position' : 'from fret ${p.lowFret}';
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => playMidi(context, p.midi),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Row(mainAxisSize: MainAxisSize.min, children: [
              CircleAvatar(radius: 6, backgroundColor: _shapeColors[p.shape]),
              const SizedBox(width: 6),
              Text('${p.shape} shape', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            ]),
            const SizedBox(height: 4),
            ChordDiagram(
              frets: p.frets,
              barreFret: fing?.barreFret,
              barreFrom: fing?.barreFrom ?? 0,
              barreTo: fing?.barreTo ?? 0,
            ),
            const SizedBox(height: 4),
            Text(pos, style: Theme.of(context).textTheme.bodySmall),
            Text(p.frets.map((f) => f ?? 'x').join(' '), style: const TextStyle(fontFamily: 'monospace', fontSize: 12)),
          ]),
        ),
      ),
    );
  }
}
