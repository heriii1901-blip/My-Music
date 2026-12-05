import 'package:flutter/material.dart';
import '../models/album.dart';
import '../models/song.dart';
import '../services/download_service.dart';
import '../widgets/album_cover.dart';
import '../widgets/artist_picker_sheet.dart';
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
  final Future<String?> Function(Song song) onDownload; // null = sukses
  final Future<void> Function(Song song) onRemoveDownload;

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
    required this.onDownload,
    required this.onRemoveDownload,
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

  bool get _allDownloaded =>
      _songs.isNotEmpty && _songs.every((s) => s.localCachePath != null);

  void _snack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  void _removeLocal(Song s) {
    setState(() => _songs.removeWhere((x) => x.id == s.id));
    if (_songs.isEmpty) Navigator.pop(context);
  }

  // ---- Download ----

  Future<String?> _download(Song s) async {
    final err = await widget.onDownload(s);
    if (!mounted) return err;
    if (err == null) {
      setState(() {
        final i = _songs.indexWhere((x) => x.id == s.id);
        if (i != -1) {
          _songs[i] = _songs[i].copyWith(
            localCachePath: DownloadService.instance.pathOf(s.id),
          );
        }
      });
    }
    return err;
  }

  Future<void> _downloadOne(Song s) async {
    final err = await _download(s);
    if (err != null && mounted) _snack(err);
  }

  Future<void> _downloadAll() async {
    final todo = _songs.where((s) => s.localCachePath == null).toList();
    if (todo.isEmpty) return;
    _snack('Download ${todo.length} lagu...');
    var failed = 0;
    for (final s in todo) {
      if (!mounted) return;
      final err = await _download(s);
      if (err != null) failed++;
    }
    if (!mounted) return;
    _snack(failed == 0
        ? 'Semua lagu sudah di-download'
        : '$failed lagu gagal di-download');
  }

  Future<void> _removeDownload(Song s) async {
    await widget.onRemoveDownload(s);
    if (!mounted) return;
    setState(() {
      final i = _songs.indexWhere((x) => x.id == s.id);
      if (i != -1) _songs[i] = _songs[i].copyWith(clearLocalPath: true);
    });
  }

  // ---- Edit / pindah / hapus ----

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

  // Kanan tiap lagu: tombol download (atau loading) + menu titik tiga
  Widget _actions(Song s) {
    final outline = Theme.of(context).colorScheme.outline;
    final downloaded = s.localCachePath != null;

    return ValueListenableBuilder<Set<String>>(
      valueListenable: DownloadService.instance.busy,
      builder: (context, busy, _) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (busy.contains(s.id))
              const SizedBox(
                width: 48,
                height: 48,
                child: Center(
                  child: SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ),
              )
            else if (!downloaded)
              IconButton(
                tooltip: 'Download',
                icon: Icon(Icons.download_rounded, color: outline),
                onPressed: () => _downloadOne(s),
              ),
            PopupMenuButton<String>(
              icon: Icon(Icons.more_vert, color: outline),
              onSelected: (v) {
                if (v == 'rename') _rename(s);
                if (v == 'move') _move(s);
                if (v == 'undownload') _removeDownload(s);
                if (v == 'delete') _delete(s);
              },
              itemBuilder: (_) => [
                const PopupMenuItem(
                  value: 'rename',
                  child: Row(children: [
                    Icon(Icons.edit_outlined, size: 20),
                    SizedBox(width: 12),
                    Text('Edit nama'),
                  ]),
                ),
                const PopupMenuItem(
                  value: 'move',
                  child: Row(children: [
                    Icon(Icons.drive_file_move_outlined, size: 20),
                    SizedBox(width: 12),
                    Text('Pindah artis/grup'),
                  ]),
                ),
                if (downloaded)
                  const PopupMenuItem(
                    value: 'undownload',
                    child: Row(children: [
                      Icon(Icons.cloud_off_outlined, size: 20),
                      SizedBox(width: 12),
                      Text('Hapus download'),
                    ]),
                  ),
                const PopupMenuItem(
                  value: 'delete',
                  child: Row(children: [
                    Icon(Icons.delete_outline,
                        size: 20, color: Colors.redAccent),
                    SizedBox(width: 12),
                    Text('Hapus', style: TextStyle(color: Colors.redAccent)),
                  ]),
                ),
              ],
            ),
          ],
        );
      },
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
                    child: AlbumCover(
                      album: Album(
                          name: a.name, artist: a.artist, songs: _songs),
                    ),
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
                      Row(
                        children: [
                          FilledButton.icon(
                            onPressed: _songs.isEmpty
                                ? null
                                : () {
                                    setState(
                                        () => _playingId = _songs.first.id);
                                    widget.onPlay(_songs.first, _songs);
                                  },
                            icon: const Icon(Icons.play_arrow_rounded),
                            label: const Text('Putar'),
                          ),
                          const SizedBox(width: 8),
                          IconButton.filledTonal(
                            tooltip: 'Download semua',
                            onPressed: _allDownloaded ? null : _downloadAll,
                            icon: Icon(_allDownloaded
                                ? Icons.download_done_rounded
                                : Icons.download_rounded),
                          ),
                        ],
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
              menu: _actions(song),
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
