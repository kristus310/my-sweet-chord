import 'dart:async';
import 'dart:convert';
import 'dart:io' show Platform;
import 'dart:math' as math;

import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:cross_file/cross_file.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../song/midi_export.dart';
import '../song/pdf_export.dart';
import '../song/song.dart';
import '../song/song_player.dart';
import '../song/song_store.dart';
import '../song/suggestions.dart';
import '../theory/chord_text.dart';
import '../theory/key.dart';
import '../theory/modulation.dart';
import '../theory/note.dart';
import 'chord_dialog.dart';
import 'songs_list_screen.dart';

const _sectionPresets = ['Intro', 'Verse', 'Pre-chorus', 'Chorus', 'Bridge', 'Solo', 'Outro'];

class _KeyResult {
  final int? tonic; // null = remove the key change
  final ScaleType scale;
  const _KeyResult(this.tonic, this.scale);
}

class SongScreen extends StatefulWidget {
  const SongScreen({super.key});

  @override
  State<SongScreen> createState() => _SongScreenState();
}

class _SongScreenState extends State<SongScreen> {
  final SongStore _store = SongStore();
  final SongPlayer _player = SongPlayer();
  final Map<SongSection, TextEditingController> _lyricCtrls = {};
  final List<String> _undo = [];
  final List<String> _redo = [];
  List<SongChord> _clip = [];
  Song _song = Song.starter();
  String _snap = '';
  int _sel = 0;
  bool _whole = false;
  Timer? _saveTimer;
  bool _saveErrorShown = false;

  @override
  void initState() {
    super.initState();
    _snap = _encode();
    _player.addListener(_onPlayer);
    _init();
  }

  void _onPlayer() {
    if (mounted) setState(() {});
  }

  Future<void> _init() async {
    try {
      final last = await _store.loadLast();
      if (last != null && mounted) _setSong(last, save: false);
    } catch (_) {}
  }

  @override
  void dispose() {
    _saveTimer?.cancel();
    _store.save(_song).catchError((_) {});
    _player.removeListener(_onPlayer);
    _player.stop();
    _player.dispose();
    _disposeCtrls();
    super.dispose();
  }

  void _disposeCtrls() {
    for (final c in _lyricCtrls.values) {
      c.dispose();
    }
    _lyricCtrls.clear();
  }

  String _encode() => jsonEncode(_song.toJson());

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  void _scheduleSave() {
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 800), () async {
      try {
        await _store.save(_song);
      } catch (e) {
        if (!_saveErrorShown) {
          _saveErrorShown = true;
          _snack('Could not save: $e');
        }
      }
    });
  }

  /// Call after changing the song. [record] = false skips the undo history
  /// (used for typing lyrics and dragging the tempo slider).
  void _changed({bool record = true}) {
    final now = _encode();
    if (record && now != _snap) {
      _undo.add(_snap);
      if (_undo.length > 60) _undo.removeAt(0);
      _redo.clear();
    }
    _snap = now;
    setState(() {});
    _scheduleSave();
  }

  void _applySnapshot(String s) {
    _player.stop();
    _disposeCtrls();
    setState(() {
      _song = Song.fromJson(jsonDecode(s) as Map<String, dynamic>);
      _sel = math.min(_sel, math.max(0, _song.sections.length - 1));
    });
    _snap = s;
    _scheduleSave();
  }

  void _doUndo() {
    if (_undo.isEmpty) return;
    _redo.add(_snap);
    _applySnapshot(_undo.removeLast());
  }

  void _doRedo() {
    if (_redo.isEmpty) return;
    _undo.add(_snap);
    _applySnapshot(_redo.removeLast());
  }

  void _setSong(Song s, {bool save = true}) {
    _player.stop();
    _disposeCtrls();
    _undo.clear();
    _redo.clear();
    setState(() {
      _song = s;
      _sel = 0;
    });
    _snap = _encode();
    if (save) _scheduleSave();
  }

  TextEditingController _lyricsCtrl(SongSection s) {
    return _lyricCtrls.putIfAbsent(s, () => TextEditingController(text: s.lyrics));
  }

  SongSection? get _section {
    if (_song.sections.isEmpty) return null;
    return _song.sections[_sel.clamp(0, _song.sections.length - 1).toInt()];
  }

  Future<String?> _askText(String title, String initial) async {
    final ctrl = TextEditingController(text: initial);
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: TextField(controller: ctrl, autofocus: true, onSubmitted: (v) => Navigator.pop(ctx, v)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, ctrl.text), child: const Text('OK')),
        ],
      ),
    );
    ctrl.dispose();
    final t = result?.trim();
    return (t == null || t.isEmpty) ? null : t;
  }

  // ---- playback ----------------------------------------------------------

  Future<void> _togglePlay() async {
    if (_player.playing || _player.loading) {
      _player.stop();
      return;
    }
    if (_song.sections.isEmpty) return;
    try {
      await _player.start(_song, _sel, _whole);
    } catch (e) {
      _snack('Audio error: $e');
    }
  }

  // ---- chord editing -----------------------------------------------------

  void _addChord(SongChord c) {
    var sec = _section;
    if (sec == null) {
      sec = SongSection(name: 'Verse');
      _song.sections.add(sec);
      _sel = 0;
    }
    sec.chords.add(c);
    _changed();
  }

  Future<void> _addChordDialog() async {
    final sec = _section;
    final r = await showChordDialog(
      context,
      defaultBeats: _song.beatsPerBar,
      key: sec == null ? _song.key : _song.keyFor(sec),
    );
    if (r?.chord != null) _addChord(r!.chord!);
  }

  Future<void> _editChord(int si, int ci) async {
    final sec = _song.sections[si];
    final key = _song.keyFor(sec);
    final r = await showChordDialog(
      context,
      initial: sec.chords[ci],
      defaultBeats: _song.beatsPerBar,
      canPaste: _clip.isNotEmpty,
      key: key,
    );
    if (r == null) return;
    if (r.action == ChordAction.delete) {
      sec.chords.removeAt(ci);
      _changed();
      return;
    }
    if (r.chord != null) sec.chords[ci] = r.chord!;
    switch (r.action) {
      case ChordAction.ok:
      case ChordAction.delete:
        break;
      case ChordAction.duplicate:
        sec.duplicateChord(ci);
      case ChordAction.moveLeft:
        sec.moveChord(ci, -1);
      case ChordAction.moveRight:
        sec.moveChord(ci, 1);
      case ChordAction.copy:
        _clip = [sec.chords[ci]];
        _snack('Copied ${sec.chords[ci].nameIn(key)}');
      case ChordAction.pasteAfter:
        sec.insertChords(ci + 1, _clip);
      case ChordAction.insertBefore:
      case ChordAction.insertAfter:
        final n = await showChordDialog(context, defaultBeats: _song.beatsPerBar, key: key);
        if (n?.chord != null) {
          sec.insertChords(r.action == ChordAction.insertBefore ? ci : ci + 1, [n!.chord!]);
        }
    }
    _changed();
  }

  /// Type or paste a chord progression ("Am F C G") and add it to a section.
  /// Shows what was read, so you can see exactly what is on the clipboard.
  Future<void> _chordsFromText(SongSection sec) async {
    final data = await Clipboard.getData('text/plain');
    final ctrl = TextEditingController(text: (data?.text ?? '').trim());
    final key = _song.keyFor(sec);
    final added = await showDialog<List<SongChord>>(
      context: context,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setD) {
        final cs = Theme.of(ctx).colorScheme;
        final r = parseChordList(ctrl.text);
        return AlertDialog(
          title: Text('Add chords to ${sec.name}'),
          content: SizedBox(
            width: 440,
            child: SingleChildScrollView(
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Type chords separated by spaces, or paste them. Example: Am F C G',
                    style: Theme.of(ctx).textTheme.bodySmall),
                const SizedBox(height: 8),
                TextField(
                  controller: ctrl,
                  minLines: 2,
                  maxLines: 5,
                  onChanged: (_) => setD(() {}),
                  decoration: InputDecoration(
                    hintText: 'Am F C G',
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.content_paste),
                      tooltip: 'Paste from the clipboard',
                      onPressed: () async {
                        final d = await Clipboard.getData('text/plain');
                        final t = d?.text?.trim() ?? '';
                        if (t.isEmpty) return;
                        final cur = ctrl.text.trim();
                        ctrl.text = cur.isEmpty ? t : '$cur $t';
                        setD(() {});
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                if (r.chords.isEmpty && r.unrecognised.isEmpty)
                  Text('Nothing to add yet.', style: TextStyle(color: cs.onSurfaceVariant))
                else
                  Wrap(spacing: 6, runSpacing: 6, children: [
                    for (final c in r.chords)
                      Chip(label: Text(SongChord(c.root, c.quality.symbol, 1).nameIn(key))),
                  ]),
                if (r.unrecognised.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text('Not recognised: ${r.unrecognised.join('  ')}', style: TextStyle(color: cs.error)),
                ],
              ]),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            FilledButton(
              onPressed: r.chords.isEmpty
                  ? null
                  : () => Navigator.pop(ctx, [for (final c in r.chords) SongChord(c.root, c.quality.symbol, _song.beatsPerBar)]),
              child: Text('Add ${r.chords.length} chord${r.chords.length == 1 ? '' : 's'}'),
            ),
          ],
        );
      }),
    );
    ctrl.dispose();
    if (added != null && added.isNotEmpty) {
      sec.chords.addAll(added);
      _changed();
    }
  }

  // ---- sections ----------------------------------------------------------

  void _addSection(String name) {
    _song.sections.add(SongSection(name: name));
    _sel = _song.sections.length - 1;
    _changed();
  }

  Future<void> _sectionAction(String action, int i) async {
    final sec = _song.sections[i];
    switch (action) {
      case 'rename':
        final n = await _askText('Rename section', sec.name);
        if (n != null) {
          sec.name = n;
          _changed();
        }
      case 'duplicate':
        _song.sections.insert(i + 1, sec.copy());
        _sel = i + 1;
        _changed();
      case 'up':
        if (i > 0) {
          _song.sections.insert(i - 1, _song.sections.removeAt(i));
          _sel = i - 1;
          _changed();
        }
      case 'down':
        if (i < _song.sections.length - 1) {
          _song.sections.insert(i + 1, _song.sections.removeAt(i));
          _sel = i + 1;
          _changed();
        }
      case 'repeat':
        await _repeatDialog(sec);
      case 'key':
        await _keyDialog(i);
      case 'transpose':
        await _transposeDialog(section: sec);
      case 'copy':
        _clip = List.of(sec.chords);
        _snack('Copied ${sec.chords.length} chords');
      case 'paste':
        if (_clip.isEmpty) {
          _snack('Nothing copied yet');
        } else {
          sec.chords.addAll(_clip);
          _changed();
        }
      case 'paste_text':
        await _chordsFromText(sec);
      case 'clear':
        sec.chords.clear();
        _changed();
      case 'delete':
        _player.stop();
        _lyricCtrls.remove(sec)?.dispose();
        _song.sections.removeAt(i);
        _sel = math.max(0, math.min(_sel, _song.sections.length - 1));
        _changed();
    }
  }

  Future<void> _repeatDialog(SongSection sec) async {
    var n = sec.repeats;
    final result = await showDialog<int>(
      context: context,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setD) {
        return AlertDialog(
          title: Text('Repeat ${sec.name}'),
          content: Row(children: [
            const Text('Play this section  '),
            DropdownButton<int>(
              value: n,
              items: [for (var i = 1; i <= 16; i++) DropdownMenuItem(value: i, child: Text('$i time${i == 1 ? '' : 's'}'))],
              onChanged: (v) => setD(() => n = v!),
            ),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(ctx, n), child: const Text('OK')),
          ],
        );
      }),
    );
    if (result != null) {
      sec.repeats = result;
      _changed();
    }
  }

  /// Key change for one section: pick any key and mode, with modulation ideas
  /// and the pivot chords the two keys share.
  Future<void> _keyDialog(int si) async {
    final sec = _song.sections[si];
    final ref = si > 0 ? _song.keyFor(_song.sections[si - 1]) : _song.key;
    int? tonic = sec.keyTonic;
    var scale = scaleByName(sec.keyScale, fallback: ref.scale);

    final result = await showDialog<_KeyResult>(
      context: context,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setD) {
        final tt = Theme.of(ctx).textTheme;
        final ideas = modulationIdeas(ref.tonic, ref.scale);
        final pivots = tonic == null ? <PivotChord>[] : pivotChords(ref.tonic, ref.scale, tonic!, scale);
        return AlertDialog(
          title: Text('Key of "${sec.name}"'),
          content: SizedBox(
            width: 480,
            child: SingleChildScrollView(
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Coming from ${ref.name}. Pick where this section goes:', style: tt.bodyMedium),
                const SizedBox(height: 8),
                for (final idea in ideas)
                  ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    selected: tonic == idea.tonic && scale == idea.scale,
                    title: Text('${idea.title}: ${idea.keyName}'),
                    subtitle: Text(idea.why),
                    onTap: () => setD(() {
                      tonic = idea.tonic;
                      scale = idea.scale;
                    }),
                  ),
                const Divider(),
                Text('Or choose any key', style: tt.titleSmall),
                const SizedBox(height: 4),
                Wrap(spacing: 6, runSpacing: 2, children: [
                  for (var i = 0; i < 12; i++)
                    ChoiceChip(label: Text(rootLabels[i]), selected: tonic == i, onSelected: (_) => setD(() => tonic = i)),
                ]),
                DropdownButton<ScaleType>(
                  isExpanded: true,
                  value: scale,
                  items: [for (final s in keyScales) DropdownMenuItem(value: s, child: Text(s.name))],
                  onChanged: (s) => setD(() => scale = s!),
                ),
                if (tonic != null) ...[
                  const SizedBox(height: 8),
                  Text('New key: ${keyDisplayName(tonic!, scale)}', style: tt.titleMedium),
                  const SizedBox(height: 4),
                  if (pivots.isEmpty)
                    Text('No chords are shared between the two keys, so this change will sound abrupt (which can be the point).',
                        style: tt.bodySmall)
                  else
                    Text(
                      'Pivot chords (in both keys, use one to glide across): '
                      '${pivots.map((p) => '${p.name} (${p.romanFrom} then ${p.romanTo})').join(', ')}',
                      style: tt.bodyMedium,
                    ),
                ],
              ]),
            ),
          ),
          actions: [
            if (sec.keyTonic != null)
              TextButton(
                onPressed: () => Navigator.pop(ctx, _KeyResult(null, scale)),
                child: const Text('Use song key'),
              ),
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            FilledButton(
              onPressed: tonic == null ? null : () => Navigator.pop(ctx, _KeyResult(tonic, scale)),
              child: const Text('Apply'),
            ),
          ],
        );
      }),
    );
    if (result == null) return;
    sec.keyTonic = result.tonic;
    sec.keyScale = result.tonic == null ? null : result.scale.name;
    _changed();
  }

  // ---- other dialogs -----------------------------------------------------

  Future<void> _openSongs() async {
    final picked = await Navigator.of(context).push<Song>(
      MaterialPageRoute(builder: (_) => SongsListScreen(store: _store, currentId: _song.id)),
    );
    if (picked != null) _setSong(picked);
  }

  Future<void> _rename() async {
    final n = await _askText('Song title', _song.title);
    if (n != null) {
      _song.title = n;
      _changed();
    }
  }

  void _showExport(String title, String text) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: SizedBox(
          width: 520,
          child: SingleChildScrollView(
            child: SelectableText(text, style: const TextStyle(fontFamily: 'monospace', fontSize: 13)),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
          FilledButton.icon(
            icon: const Icon(Icons.copy),
            label: const Text('Copy'),
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: text));
              if (ctx.mounted) Navigator.pop(ctx);
              _snack('Copied to clipboard');
            },
          ),
        ],
      ),
    );
  }

  /// Transpose the whole song, or just one [section].
  Future<void> _transposeDialog({SongSection? section}) async {
    var n = 0;
    final applied = await showDialog<int>(
      context: context,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setD) {
        final k = section == null ? _song.key : _song.keyFor(section);
        final newTonic = pc(k.tonic + n);
        return AlertDialog(
          title: Text(section == null ? 'Transpose song' : 'Transpose ${section.name}'),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              IconButton.filledTonal(icon: const Icon(Icons.remove), onPressed: () => setD(() => n--)),
              SizedBox(
                width: 140,
                child: Center(child: Text('${n > 0 ? '+' : ''}$n semitones', style: Theme.of(ctx).textTheme.titleMedium)),
              ),
              IconButton.filledTonal(icon: const Icon(Icons.add), onPressed: () => setD(() => n++)),
            ]),
            const SizedBox(height: 12),
            Text('${k.short}  →  ${tonicName(newTonic, minor: k.minor)}${k.minor ? 'm' : ''}',
                style: Theme.of(ctx).textTheme.headlineSmall),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            FilledButton(onPressed: n == 0 ? null : () => Navigator.pop(ctx, n), child: const Text('Apply')),
          ],
        );
      }),
    );
    if (applied == null) return;
    _player.stop();
    if (section == null) {
      _song.transpose(applied);
    } else {
      section.chords = [for (final c in section.chords) c.transposed(applied)];
      if (section.keyTonic != null) section.keyTonic = pc(section.keyTonic! + applied);
    }
    _changed();
  }

  Future<void> _capoDialog() async {
    final all = [for (final s in _song.sections) ...s.chords];
    final options = suggestCapo(all).take(4).toList();
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Capo helper'),
        content: SizedBox(
          width: 440,
          child: all.isEmpty
              ? const Text('Add some chords first.')
              : SingleChildScrollView(
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    const Text('Easiest open shapes for your chords. The sound stays the same; only the shapes you play change.'),
                    const SizedBox(height: 8),
                    for (final o in options)
                      ListTile(
                        title: Text(o.capo == 0 ? 'No capo' : 'Capo ${o.capo}'),
                        subtitle: Text('Play: ${o.shapes.join('  ')}'),
                        selected: o.capo == _song.capo,
                        trailing: TextButton(
                          onPressed: () {
                            _song.capo = o.capo;
                            _changed();
                            Navigator.pop(ctx);
                          },
                          child: const Text('Use'),
                        ),
                      ),
                  ]),
                ),
        ),
        actions: [
          if (_song.capo > 0)
            TextButton(
              onPressed: () {
                _song.capo = 0;
                _changed();
                Navigator.pop(ctx);
              },
              child: const Text('Remove capo'),
            ),
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
        ],
      ),
    );
  }

  Future<void> _saveFile(String name, FutureOr<List<int>> bytes) async {
    try {
      final path = await _store.saveExport(name, await bytes);
      if (Platform.isAndroid) {
        // App folders are private on Android, so hand the file to the share sheet
        // (Drive, Files, email, Bluetooth...).
        await SharePlus.instance.share(ShareParams(files: [XFile(path)], title: name));
      } else {
        _snack('Saved: $path');
      }
    } catch (e) {
      _snack('Could not save: $e');
    }
  }

  // ---- build -------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final key = _song.key;
    final sec = _section;
    final busy = _player.playing || _player.loading;

    return Scaffold(
      appBar: AppBar(
        title: InkWell(onTap: _rename, child: Text(_song.title)),
        actions: [
          IconButton(icon: const Icon(Icons.undo), tooltip: 'Undo', onPressed: _undo.isEmpty ? null : _doUndo),
          IconButton(icon: const Icon(Icons.redo), tooltip: 'Redo', onPressed: _redo.isEmpty ? null : _doRedo),
          IconButton(icon: const Icon(Icons.folder_open), tooltip: 'My songs', onPressed: _openSongs),
          PopupMenuButton<String>(
            onSelected: (v) {
              switch (v) {
                case 'new':
                  _setSong(Song.blank());
                case 'transpose':
                  _transposeDialog();
                case 'capo':
                  _capoDialog();
                case 'chordpro':
                  _showExport('ChordPro', _song.toChordPro());
                case 'text':
                  _showExport('Chord sheet', _song.toPlainText());
                case 'json':
                  _showExport('Song JSON', const JsonEncoder.withIndent('  ').convert(_song.toJson()));
                case 'midi':
                  _saveFile('${_song.title}.mid', songToMidi(_song));
                case 'pdf':
                  _saveFile('${_song.title}.pdf', songToPdf(_song));
                case 'save_pro':
                  _saveFile('${_song.title}.pro', utf8.encode(_song.toChordPro()));
                case 'save_txt':
                  _saveFile('${_song.title}.txt', utf8.encode(_song.toPlainText()));
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'new', child: Text('New song')),
              PopupMenuItem(value: 'transpose', child: Text('Transpose song...')),
              PopupMenuItem(value: 'capo', child: Text('Capo helper...')),
              PopupMenuDivider(),
              PopupMenuItem(value: 'text', child: Text('Show chord sheet (text)')),
              PopupMenuItem(value: 'chordpro', child: Text('Show ChordPro')),
              PopupMenuItem(value: 'json', child: Text('Show JSON')),
              PopupMenuDivider(),
              PopupMenuItem(value: 'pdf', child: Text('Save PDF chord sheet (.pdf)')),
              PopupMenuItem(value: 'midi', child: Text('Save MIDI file (.mid)')),
              PopupMenuItem(value: 'save_pro', child: Text('Save ChordPro file (.pro)')),
              PopupMenuItem(value: 'save_txt', child: Text('Save chord sheet (.txt)')),
            ],
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _transport(cs, tt, key, busy),
          if (_song.capo > 0)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text('Capo ${_song.capo}: chord tiles show the shapes to play.', style: tt.bodySmall),
            ),
          const SizedBox(height: 12),
          _quickAdd(cs, tt, sec),
          const SizedBox(height: 12),
          if (_song.sections.isEmpty)
            Text('No sections yet. Add one below.', style: TextStyle(color: cs.onSurfaceVariant)),
          for (var i = 0; i < _song.sections.length; i++) _sectionCard(i, cs, tt),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: PopupMenuButton<String>(
              onSelected: _addSection,
              itemBuilder: (_) => [for (final p in _sectionPresets) PopupMenuItem(value: p, child: Text(p))],
              child: const Chip(avatar: Icon(Icons.add), label: Text('Add section')),
            ),
          ),
        ],
      ),
    );
  }

  Widget _transport(ColorScheme cs, TextTheme tt, SongKey key, bool busy) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Wrap(spacing: 12, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
            FilledButton.icon(
              icon: _player.loading
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : Icon(busy ? Icons.stop : Icons.play_arrow),
              label: Text(_player.loading ? 'Loading...' : (busy ? 'Stop' : 'Play')),
              onPressed: _song.sections.isEmpty ? null : _togglePlay,
            ),
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: false, label: Text('Section')),
                ButtonSegment(value: true, label: Text('Whole song')),
              ],
              selected: {_whole},
              onSelectionChanged: (s) => setState(() => _whole = s.first),
            ),
            FilterChip(
              label: const Text('Loop'),
              selected: _player.loop,
              onSelected: (v) => setState(() => _player.loop = v),
            ),
            FilterChip(
              label: const Text('Metronome'),
              selected: _player.metronome,
              onSelected: (v) => setState(() => _player.metronome = v),
            ),
          ]),
          Row(children: [
            const Icon(Icons.speed),
            Expanded(
              child: Slider(
                min: 40,
                max: 220,
                divisions: 180,
                value: _song.bpm.toDouble().clamp(40, 220).toDouble(),
                label: '${_song.bpm}',
                onChanged: (v) {
                  _song.bpm = v.round();
                  _changed(record: false);
                },
              ),
            ),
            SizedBox(width: 64, child: Text('${_song.bpm} BPM')),
            const SizedBox(width: 12),
            DropdownButton<int>(
              value: _song.beatsPerBar.clamp(2, 7).toInt(),
              items: [for (var n = 2; n <= 7; n++) DropdownMenuItem(value: n, child: Text('$n/4'))],
              onChanged: (n) {
                _song.beatsPerBar = n!;
                _changed();
              },
            ),
          ]),
          Wrap(spacing: 12, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
            const Text('Key'),
            DropdownButton<int?>(
              value: _song.keyTonic,
              items: [
                DropdownMenuItem<int?>(value: null, child: Text(key.auto ? 'Auto (${key.name})' : 'Auto-detect')),
                for (var i = 0; i < 12; i++) DropdownMenuItem<int?>(value: i, child: Text(rootLabels[i])),
              ],
              onChanged: (v) {
                if (v != null && _song.keyTonic == null) {
                  _song.keyMinor = key.minor;
                  _song.keyScale = key.scale.name;
                }
                _song.keyTonic = v;
                if (v == null) _song.keyScale = null;
                _changed();
              },
            ),
            if (_song.keyTonic != null)
              DropdownButton<ScaleType>(
                value: scaleByName(_song.keyScale, fallback: _song.keyMinor ? naturalMinor : major),
                items: [for (final s in keyScales) DropdownMenuItem(value: s, child: Text(s.name))],
                onChanged: (s) {
                  _song.keyScale = s!.name;
                  _song.keyMinor = s.isMinorish;
                  _changed();
                },
              ),
            if (_song.keyTonic != null) Text(key.name, style: tt.titleSmall),
          ]),
        ]),
      ),
    );
  }

  Widget _quickAdd(ColorScheme cs, TextTheme tt, SongSection? sec) {
    final key = sec == null ? _song.key : _song.keyFor(sec);
    final diatonic = key.scale.intervals.length == 7 ? diatonicChords(key.tonic, key.scale) : <DiatonicChord>[];
    final last = (sec == null || sec.chords.isEmpty) ? null : sec.chords.last;
    final next = suggestNext(tonic: key.tonic, minor: key.minor, last: last);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Chords in ${key.name}', style: tt.titleSmall),
          Text('Tap to add to ${sec?.name ?? 'the song'}. You can add any chord, in or out of the key.', style: tt.bodySmall),
          const SizedBox(height: 6),
          Wrap(spacing: 8, runSpacing: 4, children: [
            for (final c in diatonic)
              ActionChip(
                label: Text('${c.triadName}  ${c.roman}'),
                onPressed: () => _addChord(SongChord(c.root, c.triad?.symbol ?? '', _song.beatsPerBar)),
              ),
          ]),
          const Divider(height: 24),
          Text(last == null ? 'Ways to start' : 'What could come after ${last.nameIn(key)}?', style: tt.titleSmall),
          const SizedBox(height: 4),
          for (final n in next)
            ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              leading: SizedBox(
                width: 100,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: ActionChip(
                    label: Text(n.toSongChord(1).nameIn(key)),
                    backgroundColor: n.borrowed ? cs.tertiaryContainer : null,
                    onPressed: () => _addChord(n.toSongChord(_song.beatsPerBar)),
                  ),
                ),
              ),
              title: Text(n.roman + (n.borrowed ? '  (outside the key)' : '')),
              subtitle: Text(n.reason),
            ),
        ]),
      ),
    );
  }

  Widget _sectionCard(int i, ColorScheme cs, TextTheme tt) {
    final sec = _song.sections[i];
    final key = _song.keyFor(sec);
    final selected = i == _sel;
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: selected ? cs.primary : Colors.transparent, width: 2),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(
              child: InkWell(
                onTap: () => setState(() => _sel = i),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Wrap(spacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
                    Text(sec.name, style: tt.titleMedium?.copyWith(color: selected ? cs.primary : null)),
                    if (sec.repeats > 1) Chip(label: Text('x${sec.repeats}'), visualDensity: VisualDensity.compact),
                    if (sec.keyTonic != null)
                      Chip(
                        avatar: const Icon(Icons.swap_vert, size: 16),
                        label: Text('Key: ${key.name}'),
                        visualDensity: VisualDensity.compact,
                        backgroundColor: cs.tertiaryContainer,
                      ),
                  ]),
                ),
              ),
            ),
            PopupMenuButton<String>(
              onSelected: (a) => _sectionAction(a, i),
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'rename', child: Text('Rename')),
                PopupMenuItem(value: 'key', child: Text('Key change...')),
                PopupMenuItem(value: 'repeat', child: Text('Repeat...')),
                PopupMenuItem(value: 'transpose', child: Text('Transpose section...')),
                PopupMenuDivider(),
                PopupMenuItem(value: 'copy', child: Text('Copy chords')),
                PopupMenuItem(value: 'paste', child: Text('Paste copied chords at end')),
                PopupMenuItem(value: 'paste_text', child: Text('Add chords from text...')),
                PopupMenuItem(value: 'clear', child: Text('Clear chords')),
                PopupMenuDivider(),
                PopupMenuItem(value: 'duplicate', child: Text('Duplicate section')),
                PopupMenuItem(value: 'up', child: Text('Move up')),
                PopupMenuItem(value: 'down', child: Text('Move down')),
                PopupMenuItem(value: 'delete', child: Text('Delete section')),
              ],
            ),
          ]),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (var j = 0; j < sec.chords.length; j++) _chordTile(i, j, sec.chords[j], key, cs),
            OutlinedButton.icon(
              icon: const Icon(Icons.add),
              label: const Text('Chord'),
              onPressed: () {
                setState(() => _sel = i);
                _addChordDialog();
              },
            ),
          ]),
          const SizedBox(height: 8),
          TextField(
            controller: _lyricsCtrl(sec),
            minLines: 2,
            maxLines: 8,
            onChanged: (t) {
              sec.lyrics = t;
              _changed(record: false);
            },
            onTap: () => setState(() => _sel = i),
            decoration: const InputDecoration(labelText: 'Lyrics / notes'),
          ),
        ]),
      ),
    );
  }

  Widget _chordTile(int si, int ci, SongChord c, SongKey key, ColorScheme cs) {
    final playing = _player.curSection == si && _player.curChord == ci;
    final outside = c.isOutOfKey(key);
    final bg = playing ? cs.primary : (outside ? cs.tertiaryContainer : cs.secondaryContainer);
    final fg = playing ? cs.onPrimary : (outside ? cs.onTertiaryContainer : cs.onSecondaryContainer);
    final roman = romanNumeral(key.tonic, c.root, c.quality);
    final shape = _song.capo > 0 ? '${keyRootName(pc(c.root - _song.capo), key.tonic, key.scale)}${c.symbol}' : null;
    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _editChord(si, ci),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(c.nameIn(key), style: TextStyle(color: fg, fontSize: 20, fontWeight: FontWeight.bold)),
            Text(roman, style: TextStyle(color: fg, fontSize: 12)),
            if (outside) Text('outside key', style: TextStyle(color: fg, fontSize: 10)),
            if (shape != null) Text('shape $shape', style: TextStyle(color: fg, fontSize: 11)),
            if (c.beats != _song.beatsPerBar) Text('${c.beats} beats', style: TextStyle(color: fg, fontSize: 11)),
          ]),
        ),
      ),
    );
  }
}
