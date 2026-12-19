import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:material_ui/material_ui.dart';

import '../audio/audio_service.dart';
import '../theory/chord.dart';
import '../theory/chord_text.dart';
import '../theory/note.dart';
import '../theory/tuning.dart';
import '../theory/voicing.dart';
import 'widgets/chord_diagram.dart';
import 'widgets/fret_inlays.dart';

class IdentifierScreen extends StatefulWidget {
  const IdentifierScreen({super.key});

  @override
  State<IdentifierScreen> createState() => _IdentifierScreenState();
}

class _IdentifierScreenState extends State<IdentifierScreen> {
  Tuning _tuning = Tuning.standard;
  int _capo = 0;
  int _fretCount = 12;
  final List<String> _basket = [];
  bool _simple = false;
  final List<int?> _frets = List<int?>.filled(6, null);

  Fingering get _fingering => Fingering(tuning: _tuning, capo: _capo, frets: _frets);

  Future<void> _play(List<int> midi, {double strumMs = 35}) async {
    try {
      await AudioService.instance.playNotes(midi, strumMs: strumMs);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Audio error: $e')));
    }
  }

  Future<void> _copy(String text, String what) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Copied $what')));
  }

  Widget _basketCard(ColorScheme cs) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 8, 12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text('Chord list', style: Theme.of(context).textTheme.titleMedium)),
            TextButton.icon(
              icon: const Icon(Icons.copy),
              label: const Text('Copy list'),
              onPressed: () => _copy(_basket.join(' '), '"${_basket.join(' ')}"'),
            ),
            TextButton(onPressed: () => setState(_basket.clear), child: const Text('Clear')),
          ]),
          Wrap(spacing: 8, runSpacing: 4, children: [
            for (var i = 0; i < _basket.length; i++)
              InputChip(label: Text(_basket[i]), onDeleted: () => setState(() => _basket.removeAt(i))),
          ]),
          const SizedBox(height: 6),
          Text(
            'Paste it into the Key finder, or into a song section (its menu: Paste chords from text).',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
          ),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final fingering = _fingering;
    final notes = fingering.midiNotes;
    final all = identifyChord(fingering.pitchClasses, bass: _simple ? null : fingering.bassPc);
    final matches = _simple ? all.where((m) => !m.omitsRoot).toList() : all;
    final shape = analyzeShape(_frets);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Chord Identifier'),
        actions: [
          IconButton(
            icon: const Icon(Icons.music_note),
            tooltip: 'Play test note (A4)',
            onPressed: () => _play([69], strumMs: 0),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Wrap(
            spacing: 16,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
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
              Row(mainAxisSize: MainAxisSize.min, children: [
                const Text('Frets '),
                DropdownButton<int>(
                  value: _fretCount,
                  items: [for (final n in [12, 15, 19, 24]) DropdownMenuItem(value: n, child: Text('$n'))],
                  onChanged: (n) => setState(() => _fretCount = n!),
                ),
              ]),
              FilterChip(
                label: const Text('Show inversions / slash chords'),
                selected: !_simple,
                onSelected: (v) => setState(() => _simple = !v),
              ),
              OutlinedButton.icon(
                icon: const Icon(Icons.clear),
                label: const Text('Clear'),
                onPressed: () => setState(() => _frets.fillRange(0, 6, null)),
              ),
              FilledButton.icon(
                icon: const Icon(Icons.play_arrow),
                label: const Text('Strum'),
                onPressed: notes.isEmpty ? null : () => _play(notes),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text('X = muted, O = open (or at the capo), tap a fret to place a finger. Tap it again to remove.',
              style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 8),
          if (_frets.any((f) => f != null))
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(children: [
                ChordDiagram(
                  frets: _frets,
                  barreFret: shape?.barreFret,
                  barreFrom: shape?.barreFrom ?? 0,
                  barreTo: shape?.barreTo ?? 0,
                  width: 110,
                  height: 130,
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(
                      matches.isEmpty ? 'No chord name yet' : matches.first.name,
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    if (matches.isNotEmpty) Text(matches.first.quality.name, style: Theme.of(context).textTheme.bodyMedium),
                  ]),
                ),
              ]),
            ),
          _Fretboard(
            tuning: _tuning,
            frets: _frets,
            fretCount: _fretCount,
            onChanged: (s, f) => setState(() => _frets[s] = f),
          ),
          const SizedBox(height: 16),
          if (notes.isNotEmpty)
            Text('Notes (low to high): ${notes.map((n) => sharpName(n)).join('  ')}',
                style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          if (_basket.isNotEmpty) _basketCard(cs),
          if (matches.isEmpty)
            Text(
              notes.length < 2
                  ? 'Place at least two notes to identify a chord.'
                  : 'No standard chord name matches these notes. Try removing a note.',
              style: TextStyle(color: cs.onSurfaceVariant),
            ),
          for (var i = 0; i < matches.length && i < 8; i++) _resultCard(matches[i], i == 0, cs),
        ],
      ),
    );
  }

  Widget _resultCard(ChordMatch m, bool best, ColorScheme cs) {
    final plain = plainChordName(m.name);
    return Card(
      color: best ? cs.primaryContainer : null,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 4, 12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text(m.name, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold))),
            if (best) const Chip(label: Text('Best match'), visualDensity: VisualDensity.compact),
            IconButton(
              icon: const Icon(Icons.copy),
              tooltip: 'Copy "$plain"',
              onPressed: () => _copy(plain, '"$plain"'),
            ),
            IconButton(
              icon: const Icon(Icons.playlist_add),
              tooltip: 'Add "$plain" to the chord list',
              onPressed: () => setState(() => _basket.add(plain)),
            ),
          ]),
          Text(m.quality.name),
          const SizedBox(height: 2),
          Text(m.tones.map((t) => '${t.note} (${t.degree})').join('   ')),
        ]),
      ),
    );
  }
}

class _Fretboard extends StatelessWidget {
  final Tuning tuning;
  final List<int?> frets;
  final int fretCount;
  final void Function(int string, int? fret) onChanged;

  const _Fretboard({required this.tuning, required this.frets, required this.fretCount, required this.onChanged});

  static const double cellH = 46;
  static const double labelW = 28;
  static const double headerH = 18;
  static const _markers = {3, 5, 7, 9, 12, 15, 17, 19, 21, 24};

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return LayoutBuilder(builder: (context, cons) {
      final avail = cons.maxWidth.isFinite ? cons.maxWidth : 600.0;
      // Fit the X, O and all frets into the width; scroll only if it gets too tight.
      final cellW = ((avail - labelW) / (fretCount + 2)).clamp(24.0, 44.0).toDouble();
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Stack(children: [
          ...fretInlays(
            firstFret: 1,
            fretCount: fretCount,
            stringCount: tuning.midi.length,
            firstFretX: labelW + cellW * 2,
            cellW: cellW,
            top: headerH,
            cellH: cellH,
            color: cs.onSurface.withValues(alpha: 0.28),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: headerH,
                child: Row(children: [
                  SizedBox(width: labelW + cellW * 2),
                  for (var f = 1; f <= fretCount; f++)
                    SizedBox(
                      width: cellW,
                      child: Center(
                        child: Text('$f',
                            style: TextStyle(
                              fontSize: 11,
                              color: _markers.contains(f) ? cs.primary : cs.onSurfaceVariant,
                              fontWeight: _markers.contains(f) ? FontWeight.bold : FontWeight.normal,
                            )),
                      ),
                    ),
                ]),
              ),
              // High string on top, like a tab.
              for (var s = tuning.midi.length - 1; s >= 0; s--) _stringRow(s, cs, cellW),
            ],
          ),
        ]),
      );
    });
  }

  Widget _stringRow(int s, ColorScheme cs, double cellW) {
    final fr = frets[s];
    return Row(children: [
      SizedBox(
        width: labelW,
        child: Center(child: Text(sharpName(tuning.midi[s]), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
      ),
      _cell(cs, cellW, selected: fr == null, text: 'X', wire: false, onTap: () => onChanged(s, null)),
      _cell(cs, cellW, selected: fr == 0, text: 'O', onTap: () => onChanged(s, 0)),
      for (var f = 1; f <= fretCount; f++)
        _cell(cs, cellW, selected: fr == f, text: '$f', onTap: () => onChanged(s, fr == f ? null : f)),
    ]);
  }

  Widget _cell(ColorScheme cs, double cellW,
      {required bool selected, required String text, required VoidCallback onTap, bool wire = true}) {
    final radius = (cellW / 2 - 1.5).clamp(9.0, 14.0).toDouble();
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: SizedBox(
        width: cellW,
        height: cellH,
        child: Stack(alignment: Alignment.center, children: [
          Container(height: 1.5, color: cs.outline),
          if (wire) Align(alignment: Alignment.centerRight, child: Container(width: 2, color: cs.outlineVariant)),
          if (selected)
            CircleAvatar(
              radius: radius,
              backgroundColor: cs.primary,
              child: Text(text,
                  style: TextStyle(color: cs.onPrimary, fontSize: radius < 12 ? 10 : 12, fontWeight: FontWeight.bold)),
            ),
        ]),
      ),
    );
  }
}
