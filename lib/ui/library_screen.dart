import 'package:material_ui/material_ui.dart';

import '../theory/chord.dart';
import '../theory/note.dart';
import '../theory/tuning.dart';
import '../theory/voicing.dart';
import 'audio_helpers.dart';
import 'widgets/piano_view.dart';
import 'widgets/chord_diagram.dart';

class LibraryScreen extends StatefulWidget {
  final int initialRoot;
  final ChordQuality? initialQuality;
  const LibraryScreen({super.key, this.initialRoot = 0, this.initialQuality});

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  late int _root = widget.initialRoot;
  late ChordQuality _quality = widget.initialQuality ?? chordQualities.first;
  Tuning _tuning = Tuning.standard;
  int _capo = 0;
  int _minStrings = 4;
  int _span = 3;
  bool _rootBass = false;
  bool _open = true;
  bool _gaps = false;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final voicings = generateVoicings(
      root: _root,
      quality: _quality,
      tuning: _tuning,
      capo: _capo,
      maxSpan: _span,
      minStrings: _minStrings,
      rootInBass: _rootBass,
      allowOpen: _open,
      allowGaps: _gaps,
    );
    final header = ChordMatch(
      root: _root,
      bass: _root,
      quality: _quality,
      omitsFifth: false,
      score: 0,
      pitchClasses: {for (final i in _quality.intervals) pc(_root + i)},
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Chord Library')),
      body: ListView(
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
          const SizedBox(height: 12),
          DropdownButton<ChordQuality>(
            isExpanded: true,
            value: _quality,
            items: [
              for (final q in chordQualities)
                DropdownMenuItem(
                  value: q,
                  child: Text('${q.symbol.isEmpty ? 'maj' : q.symbol}  -  ${q.name}'),
                ),
            ],
            onChanged: (q) => setState(() => _quality = q!),
          ),
          const SizedBox(height: 8),
          Wrap(spacing: 16, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
            DropdownButton<Tuning>(
              value: _tuning,
              items: [for (final t in Tuning.all) DropdownMenuItem(value: t, child: Text(t.name))],
              onChanged: (t) => setState(() => _tuning = t!),
            ),
            Row(mainAxisSize: MainAxisSize.min, children: [
              const Text('Capo '),
              DropdownButton<int>(
                value: _capo,
                items: [for (var i = 0; i <= 9; i++) DropdownMenuItem(value: i, child: Text(i == 0 ? 'none' : '$i'))],
                onChanged: (c) => setState(() => _capo = c!),
              ),
            ]),
          ]),
          const SizedBox(height: 8),
          Wrap(spacing: 16, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
            Row(mainAxisSize: MainAxisSize.min, children: [
              const Text('Min strings  '),
              SegmentedButton<int>(
                segments: [for (final v in [3, 4, 5, 6]) ButtonSegment(value: v, label: Text('$v'))],
                selected: {_minStrings},
                onSelectionChanged: (s) => setState(() => _minStrings = s.first),
              ),
            ]),
            Row(mainAxisSize: MainAxisSize.min, children: [
              const Text('Max stretch (frets)  '),
              SegmentedButton<int>(
                segments: [for (final v in [3, 4, 5]) ButtonSegment(value: v, label: Text('$v'))],
                selected: {_span},
                onSelectionChanged: (s) => setState(() => _span = s.first),
              ),
            ]),
            FilterChip(
              label: const Text('Root in bass only'),
              selected: _rootBass,
              onSelected: (v) => setState(() => _rootBass = v),
            ),
            FilterChip(
              label: const Text('Allow open strings'),
              selected: _open,
              onSelected: (v) => setState(() => _open = v),
            ),
            FilterChip(
              label: const Text('Allow muted gaps (jazz shapes)'),
              selected: _gaps,
              onSelected: (v) => setState(() => _gaps = v),
            ),
          ]),
          const Divider(height: 32),
          Text('${header.rootName}${_quality.symbol}  (${_quality.name})', style: tt.headlineSmall),
          const SizedBox(height: 4),
          Text(header.tones.map((t) => '${t.note} (${t.degree})').join('   '),
              style: tt.bodyLarge?.copyWith(color: cs.onSurfaceVariant)),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: PianoView(
              labels: {for (final t in header.tones) t.pc: t.note},
              rootPc: _root,
              height: 110,
              onKey: (m) => playMidi(context, [m], strumMs: 0),
            ),
          ),
          const SizedBox(height: 12),
          if (voicings.isEmpty)
            Text('No voicings found with these filters. Try more stretch, fewer strings, or allow open strings.',
                style: TextStyle(color: cs.onSurfaceVariant))
          else ...[
            Text('${voicings.length} voicings, best first. Tap one to hear it.', style: tt.bodySmall),
            const SizedBox(height: 8),
            Wrap(spacing: 12, runSpacing: 12, children: [
              for (final v in voicings) _VoicingCard(v: v, onPlay: () => playMidi(context, v.midi)),
            ]),
          ],
        ],
      ),
    );
  }
}

class _VoicingCard extends StatelessWidget {
  final Voicing v;
  final VoidCallback onPlay;
  const _VoicingCard({required this.v, required this.onPlay});

  @override
  Widget build(BuildContext context) {
    final sub = [
      v.lowestFret == 0 ? 'open' : 'fret ${v.lowestFret}',
      '${v.fingers} finger${v.fingers == 1 ? '' : 's'}',
      if (v.hasBarre) 'barre',
    ].join(' · ');
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onPlay,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(v.toMatch().name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 4),
            ChordDiagram(frets: v.frets, barreFret: v.barreFret, barreFrom: v.barreFrom, barreTo: v.barreTo),
            const SizedBox(height: 4),
            Text(sub, style: Theme.of(context).textTheme.bodySmall),
          ]),
        ),
      ),
    );
  }
}
