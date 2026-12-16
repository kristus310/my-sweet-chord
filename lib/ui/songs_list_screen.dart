import 'package:material_ui/material_ui.dart';

import '../song/song.dart';
import '../song/song_store.dart';

/// Lists saved songs. Pops with the chosen (or a new blank) [Song].
class SongsListScreen extends StatefulWidget {
  final SongStore store;
  final String currentId;
  const SongsListScreen({super.key, required this.store, required this.currentId});

  @override
  State<SongsListScreen> createState() => _SongsListScreenState();
}

class _SongsListScreenState extends State<SongsListScreen> {
  late Future<List<SongInfo>> _future = widget.store.list();

  String _fmt(DateTime d) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${d.year}-${two(d.month)}-${two(d.day)} ${two(d.hour)}:${two(d.minute)}';
  }

  Future<void> _delete(SongInfo info) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete song?'),
        content: Text('"${info.title}" will be permanently deleted.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete')),
        ],
      ),
    );
    if (ok != true) return;
    await widget.store.delete(info.id);
    setState(() => _future = widget.store.list());
  }

  Future<void> _open(SongInfo info) async {
    final song = await widget.store.load(info.id);
    if (!mounted) return;
    if (song == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not open that song file.')));
      return;
    }
    Navigator.pop(context, song);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My songs')),
      floatingActionButton: FloatingActionButton.extended(
        icon: const Icon(Icons.add),
        label: const Text('New song'),
        onPressed: () => Navigator.pop(context, Song.blank()),
      ),
      body: FutureBuilder<List<SongInfo>>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) return Center(child: Text('Could not read songs: ${snap.error}'));
          final songs = snap.data ?? [];
          if (songs.isEmpty) return const Center(child: Text('No saved songs yet.'));
          return ListView(children: [
            for (final s in songs)
              ListTile(
                leading: Icon(s.id == widget.currentId ? Icons.music_note : Icons.music_note_outlined),
                title: Text(s.title),
                subtitle: Text('Edited ${_fmt(s.modified)}'),
                onTap: () => _open(s),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline),
                  tooltip: 'Delete',
                  onPressed: () => _delete(s),
                ),
              ),
          ]);
        },
      ),
    );
  }
}
