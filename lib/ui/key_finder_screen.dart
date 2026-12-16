import 'package:flutter/services.dart' show Clipboard;
import 'package:material_ui/material_ui.dart';

import '../theory/chord.dart';
import '../theory/key.dart';

class KeyFinderScreen extends StatefulWidget {
  final bool embedded;
  const KeyFinderScreen({super.key, this.embedded = false});

  @override
  State<KeyFinderScreen> createState() => _KeyFinderScreenState();
}

class _KeyFinderScreenState extends State<KeyFinderScreen> {
  final TextEditingController _ctrl = TextEditingController(text: 'C Am F G');
  bool _modes = true;

  static const _examples = ['C Am F G', 'Am F C G', 'Am Dm E7 Am', 'Em C G D', 'Dm7 G7 Cmaj7', 'Am G F E', 'Am D Am D', 'D G D C'];

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _paste() async {
    final data = await Clipboard.getData('text/plain');
    final t = data?.text?.trim() ?? '';
    if (t.isEmpty) return;
    final cur = _ctrl.text.trim();
    setState(() => _ctrl.text = cur.isEmpty ? t : '$cur $t');
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    final tokens = _ctrl.text.split(RegExp(r'[\s,|]+')).where((t) => t.isNotEmpty).toList();
    final chords = <ChordInput>[];
    final bad = <String>[];
    for (final t in tokens) {
      final c = ChordInput.parse(t);
      if (c == null) {
        bad.add(t);
      } else {
        chords.add(c);
      }
    }
    final List<KeyMatch> keys = chords.isEmpty ? [] : findKeys(chords, includeModes: _modes).take(5).toList();

    return Scaffold(
      appBar: widget.embedded ? null : AppBar(title: const Text('Key Finder')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _ctrl,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: 'Chords, in song order',
              hintText: 'Am F C G',
              helperText: 'Separate with spaces. Examples: Am7  F#m7b5  Bbmaj7  Cadd9  G7  Dsus4',
              suffixIcon: IconButton(icon: const Icon(Icons.content_paste), tooltip: 'Paste chords from the clipboard', onPressed: _paste),
            ),
          ),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 4, children: [
            for (final e in _examples)
              ActionChip(
                label: Text(e),
                onPressed: () => setState(() => _ctrl.text = e),
              ),
          ]),
          const SizedBox(height: 8),
          FilterChip(
            label: const Text('Include modes (dorian, mixolydian...) and harmonic minor'),
            selected: _modes,
            onSelected: (v) => setState(() => _modes = v),
          ),
          if (bad.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text("Couldn't read: ${bad.join('  ')}", style: TextStyle(color: cs.error)),
          ],
          const SizedBox(height: 16),
          if (keys.isEmpty)
            Text('Type at least one chord to see which keys fit.', style: TextStyle(color: cs.onSurfaceVariant))
          else ...[
            if (keys.length > 1 && keys[0].score - keys[1].score <= 3)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  'Close call: ${keys[0].name} and ${keys[1].name} fit about equally. '
                  'They share the same notes, so the first and last chords are the best hint to which one feels like "home".',
                  style: tt.bodyMedium,
                ),
              ),
            Text('Red chips are chords that are not in that key (borrowed or chromatic chords).', style: tt.bodySmall),
            const SizedBox(height: 8),
            for (var i = 0; i < keys.length; i++) _keyCard(keys[i], chords, i == 0, cs, tt),
          ],
        ],
      ),
    );
  }

  Widget _keyCard(KeyMatch k, List<ChordInput> chords, bool best, ColorScheme cs, TextTheme tt) {
    final fit = k.inKey.where((b) => b).length;
    return Card(
      color: best ? cs.primaryContainer : null,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text(k.name, style: tt.headlineSmall?.copyWith(fontWeight: FontWeight.bold))),
            if (best) const Chip(label: Text('Best match')),
          ]),
          Text('$fit of ${chords.length} chords fit this key', style: tt.bodyMedium),
          const SizedBox(height: 8),
          Wrap(spacing: 6, runSpacing: 6, children: [
            for (var j = 0; j < chords.length; j++)
              Chip(
                backgroundColor: k.inKey[j] ? null : cs.errorContainer,
                label: Text(
                  '${chords[j].name}  ${k.romans[j]}',
                  style: TextStyle(color: k.inKey[j] ? null : cs.onErrorContainer),
                ),
              ),
          ]),
        ]),
      ),
    );
  }
}
