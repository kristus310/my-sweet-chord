import 'package:material_ui/material_ui.dart';

import '../song/song.dart';
import '../theory/chord.dart';
import '../theory/note.dart';

enum ChordAction { ok, delete, duplicate, moveLeft, moveRight, insertBefore, insertAfter, copy, pasteAfter }

class ChordDialogResult {
  final SongChord? chord;
  final ChordAction action;
  const ChordDialogResult(this.chord, this.action);
}

/// Add or edit a chord. When editing, also offers move, duplicate, insert,
/// copy and paste. Returns null if cancelled.
Future<ChordDialogResult?> showChordDialog(
  BuildContext context, {
  SongChord? initial,
  required int defaultBeats,
  bool canPaste = false,
  SongKey? key,
}) {
  return showDialog<ChordDialogResult>(
    context: context,
    builder: (_) => _ChordDialog(initial: initial, defaultBeats: defaultBeats, canPaste: canPaste, songKey: key),
  );
}

class _ChordDialog extends StatefulWidget {
  final SongChord? initial;
  final int defaultBeats;
  final bool canPaste;
  final SongKey? songKey;
  const _ChordDialog({required this.initial, required this.defaultBeats, required this.canPaste, required this.songKey});

  @override
  State<_ChordDialog> createState() => _ChordDialogState();
}

class _ChordDialogState extends State<_ChordDialog> {
  late int _root = widget.initial?.root ?? 0;
  late String _symbol = widget.initial?.symbol ?? '';
  late int _beats = widget.initial?.beats ?? widget.defaultBeats;
  final TextEditingController _ctrl = TextEditingController();
  String? _typeError;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  SongChord get _current => SongChord(_root, _symbol, _beats);

  void _onTyped(String t) {
    final c = ChordInput.parse(t);
    setState(() {
      if (c != null) {
        _root = c.root;
        _symbol = c.quality.symbol;
        _typeError = null;
      } else {
        _typeError = t.trim().isEmpty ? null : 'Not recognised';
      }
    });
  }

  void _done(ChordAction a) => Navigator.pop(context, ChordDialogResult(_current, a));

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final editing = widget.initial != null;
    final k = widget.songKey;
    final name = k == null ? _current.name : _current.nameIn(k);
    final outside = k != null && _current.isOutOfKey(k);

    return AlertDialog(
      title: Text(editing ? 'Edit chord' : 'Add chord'),
      content: SizedBox(
        width: 460,
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            TextField(
              controller: _ctrl,
              onChanged: _onTyped,
              decoration: InputDecoration(labelText: 'Type a chord', hintText: 'F#m7b5', errorText: _typeError),
            ),
            const SizedBox(height: 12),
            Row(children: [
              Text(name, style: tt.headlineMedium),
              const SizedBox(width: 12),
              if (outside) Chip(label: const Text('outside the key'), backgroundColor: cs.tertiaryContainer),
            ]),
            const SizedBox(height: 8),
            Wrap(spacing: 6, runSpacing: 2, children: [
              for (var i = 0; i < 12; i++)
                ChoiceChip(
                  label: Text(rootLabels[i]),
                  selected: _root == i,
                  onSelected: (_) => setState(() => _root = i),
                ),
            ]),
            const SizedBox(height: 8),
            DropdownButton<String>(
              isExpanded: true,
              value: _current.quality.symbol,
              items: [
                for (final q in chordQualities)
                  DropdownMenuItem(value: q.symbol, child: Text('${q.symbol.isEmpty ? 'maj' : q.symbol}  -  ${q.name}')),
              ],
              onChanged: (s) => setState(() => _symbol = s!),
            ),
            Row(children: [
              const Text('Length  '),
              DropdownButton<int>(
                value: _beats,
                items: [for (var b = 1; b <= 16; b++) DropdownMenuItem(value: b, child: Text('$b beat${b == 1 ? '' : 's'}'))],
                onChanged: (b) => setState(() => _beats = b!),
              ),
            ]),
            if (editing) ...[
              const Divider(height: 24),
              Wrap(spacing: 8, runSpacing: 4, children: [
                ActionChip(avatar: const Icon(Icons.arrow_back, size: 18), label: const Text('Move left'), onPressed: () => _done(ChordAction.moveLeft)),
                ActionChip(avatar: const Icon(Icons.arrow_forward, size: 18), label: const Text('Move right'), onPressed: () => _done(ChordAction.moveRight)),
                ActionChip(avatar: const Icon(Icons.copy_all, size: 18), label: const Text('Duplicate'), onPressed: () => _done(ChordAction.duplicate)),
                ActionChip(avatar: const Icon(Icons.keyboard_double_arrow_left, size: 18), label: const Text('Insert before'), onPressed: () => _done(ChordAction.insertBefore)),
                ActionChip(avatar: const Icon(Icons.keyboard_double_arrow_right, size: 18), label: const Text('Insert after'), onPressed: () => _done(ChordAction.insertAfter)),
                ActionChip(avatar: const Icon(Icons.content_copy, size: 18), label: const Text('Copy'), onPressed: () => _done(ChordAction.copy)),
                if (widget.canPaste)
                  ActionChip(avatar: const Icon(Icons.content_paste, size: 18), label: const Text('Paste after'), onPressed: () => _done(ChordAction.pasteAfter)),
              ]),
            ],
          ]),
        ),
      ),
      actions: [
        if (editing)
          TextButton(
            onPressed: () => Navigator.pop(context, const ChordDialogResult(null, ChordAction.delete)),
            child: const Text('Delete'),
          ),
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        FilledButton(onPressed: () => _done(ChordAction.ok), child: const Text('OK')),
      ],
    );
  }
}
