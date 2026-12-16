import 'package:material_ui/material_ui.dart';

import '../theory/chord.dart';
import '../theory/key.dart';
import '../theory/note.dart';
import '../theory/voicing.dart';
import 'audio_helpers.dart';
import 'library_screen.dart';

class KeyExplorerScreen extends StatefulWidget {
  final bool embedded;
  const KeyExplorerScreen({super.key, this.embedded = false});

  @override
  State<KeyExplorerScreen> createState() => _KeyExplorerScreenState();
}

class _KeyExplorerScreenState extends State<KeyExplorerScreen> {
  int _tonic = 0;
  ScaleType _scale = major;
  bool _playing = false;

  Future<void> _playScale() async {
    if (_playing) return;
    setState(() => _playing = true);
    final base = 60 + _tonic;
    final notes = [for (final i in _scale.intervals) base + i, base + 12];
    for (final n in notes) {
      if (!mounted) return;
      await playMidi(context, [n], strumMs: 0);
      await Future.delayed(const Duration(milliseconds: 380));
    }
    if (mounted) setState(() => _playing = false);
  }

  void _openLibrary(int root, ChordQuality q) {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => LibraryScreen(initialRoot: root, initialQuality: q),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final names = spellScale(_tonic, _scale);
    final isSeven = _scale.intervals.length == 7;
    final chords = isSeven ? diatonicChords(_tonic, _scale) : <DiatonicChord>[];

    return Scaffold(
      appBar: widget.embedded ? null : AppBar(title: const Text('Key Explorer')),
      body: ListView(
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
          const SizedBox(height: 12),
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
              label: const Text('Play scale'),
              onPressed: _playing ? null : _playScale,
            ),
          ]),
          const SizedBox(height: 16),
          Text('${names.first} ${_scale.name}', style: tt.headlineSmall),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (var i = 0; i < names.length; i++)
              Chip(
                avatar: CircleAvatar(
                  backgroundColor: cs.primary,
                  child: Text('${i + 1}', style: TextStyle(color: cs.onPrimary, fontSize: 11)),
                ),
                label: Text(names[i], style: const TextStyle(fontWeight: FontWeight.bold)),
              ),
          ]),
          const Divider(height: 32),
          if (!isSeven)
            Text('Diatonic chords are shown for 7-note scales.', style: TextStyle(color: cs.onSurfaceVariant))
          else ...[
            Text('Chords in this key', style: tt.titleMedium),
            Text('Tap a chord to see every way to play it. Tap the speaker to hear it.', style: tt.bodySmall),
            const SizedBox(height: 8),
            for (final c in chords)
              Card(
                child: ListTile(
                  leading: SizedBox(width: 52, child: Center(child: Text(c.roman, style: tt.titleMedium))),
                  title: Text(c.triadName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                  subtitle: Text('7th chord: ${c.seventhName}  (${c.romanSeventh})'),
                  onTap: c.triad == null ? null : () => _openLibrary(c.root, c.triad!),
                  trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                    if (c.seventh != null)
                      TextButton(
                        onPressed: () => _openLibrary(c.root, c.seventh!),
                        child: Text(c.seventhName),
                      ),
                    IconButton(
                      icon: const Icon(Icons.volume_up),
                      tooltip: 'Play',
                      onPressed: c.triad == null
                          ? null
                          : () => playMidi(context, rootPositionMidi(c.root, c.triad!.intervals)),
                    ),
                  ]),
                ),
              ),
          ],
        ],
      ),
    );
  }
}
