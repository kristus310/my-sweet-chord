import 'package:material_ui/material_ui.dart';

import '../theory/key.dart';
import '../theory/note.dart';
import '../theory/tuning.dart';
import 'audio_helpers.dart';
import 'widgets/fretboard_view.dart';
import 'widgets/piano_view.dart';

/// Scale / mode explorer with a fretboard or piano overlay.
class ScalesScreen extends StatefulWidget {
  const ScalesScreen({super.key});

  @override
  State<ScalesScreen> createState() => _ScalesScreenState();
}

class _ScalesScreenState extends State<ScalesScreen> {
  int _tonic = 0;
  ScaleType _scale = major;
  bool _guitar = true;
  bool _degrees = false;
  Tuning _tuning = Tuning.standard;
  bool _playing = false;
  int _fretCount = 12;

  static const _majorSteps = [0, 2, 4, 5, 7, 9, 11];
  static const _intervalNames = ['1', 'b2', '2', 'b3', '3', '4', 'b5', '5', 'b6', '6', 'b7', '7'];

  List<String> _degreeLabels() {
    final iv = _scale.intervals;
    if (iv.length == 7) {
      return [
        for (var k = 0; k < 7; k++)
          () {
            final d = iv[k] - _majorSteps[k];
            return '${d < 0 ? 'b' * -d : '#' * d}${k + 1}';
          }()
      ];
    }
    return [for (final i in iv) _intervalNames[i]];
  }

  Future<void> _playScale() async {
    if (_playing) return;
    setState(() => _playing = true);
    final base = 60 + _tonic;
    for (final n in [for (final i in _scale.intervals) base + i, base + 12]) {
      if (!mounted) return;
      await playMidi(context, [n], strumMs: 0);
      await Future.delayed(const Duration(milliseconds: 380));
    }
    if (mounted) setState(() => _playing = false);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final names = spellScale(_tonic, _scale);
    final degs = _degreeLabels();
    final labels = <int, String>{
      for (var i = 0; i < _scale.intervals.length; i++) pc(_tonic + _scale.intervals[i]): _degrees ? degs[i] : names[i],
    };

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Wrap(spacing: 8, runSpacing: 4, children: [
          for (var i = 0; i < 12; i++)
            ChoiceChip(
              label: Text(rootLabels[i]),
              selected: _tonic == i,
              onSelected: (_) => setState(() => _tonic = i),
            ),
        ]),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(
            child: DropdownButton<ScaleType>(
              isExpanded: true,
              value: _scale,
              items: [for (final s in allScales) DropdownMenuItem(value: s, child: Text(s.name))],
              onChanged: (s) => setState(() => _scale = s!),
            ),
          ),
          const SizedBox(width: 12),
          FilledButton.icon(
            icon: const Icon(Icons.play_arrow),
            label: const Text('Play'),
            onPressed: _playing ? null : _playScale,
          ),
        ]),
        const SizedBox(height: 8),
        Wrap(spacing: 12, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: true, label: Text('Guitar'), icon: Icon(Icons.queue_music)),
              ButtonSegment(value: false, label: Text('Piano'), icon: Icon(Icons.piano)),
            ],
            selected: {_guitar},
            onSelectionChanged: (s) => setState(() => _guitar = s.first),
          ),
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: false, label: Text('Note names')),
              ButtonSegment(value: true, label: Text('Degrees')),
            ],
            selected: {_degrees},
            onSelectionChanged: (s) => setState(() => _degrees = s.first),
          ),
          if (_guitar)
            DropdownButton<Tuning>(
              value: _tuning,
              items: [for (final t in Tuning.all) DropdownMenuItem(value: t, child: Text(t.name))],
              onChanged: (t) => setState(() => _tuning = t!),
            ),
          if (_guitar)
            Row(mainAxisSize: MainAxisSize.min, children: [
              const Text('Frets '),
              DropdownButton<int>(
                value: _fretCount,
                items: [for (final n in [12, 15, 19, 24]) DropdownMenuItem(value: n, child: Text('$n'))],
                onChanged: (n) => setState(() => _fretCount = n!),
              ),
            ]),
        ]),
        const SizedBox(height: 16),
        Text('${names.first} ${_scale.name}', style: tt.headlineSmall),
        const SizedBox(height: 4),
        Text(
          [for (var i = 0; i < names.length; i++) '${names[i]} (${degs[i]})'].join('   '),
          style: tt.bodyLarge?.copyWith(color: cs.onSurfaceVariant),
        ),
        const SizedBox(height: 4),
        Text('The bold-colored dot is the root. Tap any note to hear it.', style: tt.bodySmall),
        const SizedBox(height: 12),
        if (_guitar)
          FretboardView(
            tuning: _tuning,
            labels: labels,
            rootPc: _tonic,
            fretCount: _fretCount,
            onNote: (m) => playMidi(context, [m], strumMs: 0),
          )
        else
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: PianoView(
              labels: labels,
              rootPc: _tonic,
              onKey: (m) => playMidi(context, [m], strumMs: 0),
            ),
          ),
      ],
    );
  }
}
