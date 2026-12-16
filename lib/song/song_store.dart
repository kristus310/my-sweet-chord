import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import 'song.dart';

class SongInfo {
  final String id;
  final String title;
  final DateTime modified;
  const SongInfo(this.id, this.title, this.modified);
}

/// Saves each song as a readable JSON file in the app's documents folder
/// (on Linux that is ~/Documents/my_sweet_chord/songs).
class SongStore {
  Future<Directory> _dir() async {
    final base = await getApplicationDocumentsDirectory();
    final d = Directory('${base.path}/my_sweet_chord/songs');
    if (!await d.exists()) await d.create(recursive: true);
    return d;
  }

  Future<File> _lastFile() async {
    final base = await getApplicationDocumentsDirectory();
    final d = Directory('${base.path}/my_sweet_chord');
    if (!await d.exists()) await d.create(recursive: true);
    return File('${d.path}/last_song.txt');
  }

  Future<void> save(Song s) async {
    final f = File('${(await _dir()).path}/${s.id}.json');
    await f.writeAsString(const JsonEncoder.withIndent('  ').convert(s.toJson()));
    await (await _lastFile()).writeAsString(s.id);
  }

  Future<Song?> load(String id) async {
    final f = File('${(await _dir()).path}/$id.json');
    if (!await f.exists()) return null;
    try {
      return Song.fromJson(Map<String, dynamic>.from(jsonDecode(await f.readAsString()) as Map));
    } catch (_) {
      return null;
    }
  }

  Future<Song?> loadLast() async {
    final lf = await _lastFile();
    if (!await lf.exists()) return null;
    final id = (await lf.readAsString()).trim();
    return id.isEmpty ? null : load(id);
  }

  Future<List<SongInfo>> list() async {
    final out = <SongInfo>[];
    await for (final e in (await _dir()).list()) {
      if (e is! File || !e.path.endsWith('.json')) continue;
      try {
        final j = Map<String, dynamic>.from(jsonDecode(await e.readAsString()) as Map);
        out.add(SongInfo(
          (j['id'] as String?) ?? e.uri.pathSegments.last.replaceAll('.json', ''),
          (j['title'] as String?) ?? 'Untitled song',
          (await e.lastModified()),
        ));
      } catch (_) {}
    }
    out.sort((a, b) => b.modified.compareTo(a.modified));
    return out;
  }

  Future<void> delete(String id) async {
    final f = File('${(await _dir()).path}/$id.json');
    if (await f.exists()) await f.delete();
  }

  /// Writes an exported file (MIDI, ChordPro, ...) to
  /// ~/Documents/my_sweet_chord/exports and returns its path.
  Future<String> saveExport(String fileName, List<int> bytes) async {
    final base = await getApplicationDocumentsDirectory();
    final d = Directory('${base.path}/my_sweet_chord/exports');
    if (!await d.exists()) await d.create(recursive: true);
    final safe = fileName.replaceAll(RegExp(r'[^A-Za-z0-9 _.-]'), '_');
    final f = File('${d.path}/$safe');
    await f.writeAsBytes(bytes);
    return f.path;
  }
}
