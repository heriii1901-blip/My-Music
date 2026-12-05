import 'package:flutter/material.dart';
import '../models/album.dart';
import '../models/song.dart';
import '../widgets/artist_picker_sheet.dart';
import '../widgets/generated_cover.dart';
import '../widgets/now_playing_bar.dart';
import '../widgets/song_tile.dart';

/// Aksi ke lagu. Return null kalau sukses, atau pesan error.
typedef SongAction = Future<String?> Function(Song song, String value);

class AlbumDetailScreen extends StatefulWidget {
  final Album album;
  final String? playingId;
  final Set<String> favoriteIds; // sama dengan milik HomeScreen
  final void Function(Song song, List<Song> queue) onPlay;
  final void Function(Song song) onToggleFavorite;
  final List<String> allArtists;
  final SongAction onRename; // value = judul baru
  final SongAction onMove; // value = nama artis tujuan
  final Future<String?> Function(Song song) onDelete;

  const AlbumDetailScreen({
    super.key,
    required this.album,
    required this.playingId,
    required this.favoriteIds,
    required this.onPlay,
    required this.onToggleFavorite,
    required this.allArtists,
    required this.onRename,
    required this.onMove,
    required this.onDelete,
  });

  @override
  State<AlbumDetailScreen> createState() => _AlbumDetailScreenState();
}

class _AlbumDetailScreenState extends State<AlbumDetailScreen> {
  String? _playingId;
  late List<Song> _songs;

  @override
  void initState() {
    super.initState();
    _playingId = widget.playingId;
    _songs = List.of(widget.album.songs);
  }

  void _snack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  void _removeLocal(Song s) {
    setState(() => _songs.removeWhere((x) => x.id == s.id));
    if (_songs.isEmpty) Navigator.pop(context);
  }

  Future<void> _rename(Song s) async {
    final ctrl = TextEditingController(text: s.title);
    final newTitle = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Edit nama lagu'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(border: OutlineInputBorder()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    if (newTitle == null || newTitle.isEmpty || newTitle == s.title) return;

    final err = await widget.onRename(s, newTitle);
    if (!mounted) return;
    if (err != null) {
      _snack(err);
      return;
    }
    setState(() {
      final i = _songs.indexWhere((x) => x.id == s.id);
      if (i != -1) _songs[i] = _songs[i].copyWith(title: newTitle);
    });
  }

  Future<void> _move(Song s) async {
    final target = await showArtistPickerSheet(
      context,
      widget.allArtists,
      exclude: widget.album.artist,
    );
    if (target == null || target.trim().isEmpty) return;

    final err = await widget.onMove(s, target.trim());
    if (!mounted) return;
    if (err != null) {
      _snack(err);
      return;
    }
    _snack('Dipindah ke ${target.trim()}');
    _removeLocal(s);
  }

  Future<void> _delete(Song s) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus lagu?'),
        content: Text('"${s.title}" bakal dihapus permanen, termasuk dari R2.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (ok != true) return;

    final err = await widget.onDelete(s);
    if (!mounted) return;
    if (err != null) {
      _snack(err);
      return;
    }
    _removeLocal(s);
  }

  Widget _menu(Song s) {
    return PopupMenuButton<String>(
      icon: Icon(Icons.more_vert, color: Theme.of(context).colorScheme.outline),
      onSelected: (v) {
        if (v == 'rename') _rename(s);
        if (v == 'move') _move(s);
        if (v == 'delete') _delete(s);
      },
      itemBuilder: (_) => const [
        PopupMenuItem(
          value: 'rename',
          child: Row(children: [
            Icon(Icons.edit_outlined, size: 20),
            SizedBox(width: 12),
            Text('Edit nama'),
          ]),
        ),
        PopupMenuItem(
          value: 'move',
          child: Row(children: [
            Icon(Icons.drive_file_move_outlined, size: 20),
            SizedBox(width: 12),
            Text('Pindah artis/grup'),
          ]),
        ),
        PopupMenuItem(
          value: 'delete',
          child: Row(children: [
            Icon(Icons.delete_outline, size: 20, color: Colors.redAccent),
            SizedBox(width: 12),
            Text('Hapus', style: TextStyle(color: Colors.redAccent)),
          ]),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final a = widget.album;
    final outline = Theme.of(context).colorScheme.outline;

    return Scaffold(
      appBar: AppBar(title: Text(a.name)),
      bottomNavigationBar: const NowPlayingBar(),
      body: ListView(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox(
                    width: 120,
                    height: 120,
                    child: GeneratedCover(title: a.name),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        a.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(a.artist, style: TextStyle(color: outline)),
                      const SizedBox(height: 2),
                      Text(
                        '${_songs.length} lagu',
                        style: TextStyle(fontSize: 12, color: outline),
                      ),
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        onPressed: _songs.isEmpty
                            ? null
                            : () {
                                setState(() => _playingId = _songs.first.id);
                                widget.onPlay(_songs.first, _songs);
                              },
                        icon: const Icon(Icons.play_arrow_rounded),
                        label: const Text('Putar'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          for (final song in _songs)
            SongTile(
              key: ValueKey(song.id),
              song: song,
              coverTitle: a.name,
              isPlaying: song.id == _playingId,
              isFavorite: widget.favoriteIds.contains(song.id),
              menu: _menu(song),
              onTap: () {
                setState(() => _playingId = song.id);
                widget.onPlay(song, _songs);
              },
              onFavorite: () {
                widget.onToggleFavorite(song);
                setState(() {});
              },
            ),
        ],
      ),
    );
  }
}
