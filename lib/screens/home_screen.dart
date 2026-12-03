import 'package:flutter/material.dart';
import '../data/demo_data.dart';
import '../models/album.dart';
import '../models/song.dart';
import '../services/r2_service.dart';
import '../widgets/floating_nav_bar.dart';
import 'albums_screen.dart';
import 'song_folders_screen.dart';
import 'upload_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Song> _songs = [];
  List<Album> _albums = [];
  // TODO: simpan favorit permanen (mis. shared_preferences), sekarang hilang saat app ditutup
  final Set<String> _favoriteIds = {};
  bool _loading = true;
  String? _error;
  String? _playingId;
  int _tab = 1; // 0 = lagu (folder), 1 = album

  @override
  void initState() {
    super.initState();
    _loadLibrary();
  }

  Future<void> _loadLibrary() async {
    // Mode contoh: tanpa R2/token, buat ngerevisi tampilan
    if (kDemoMode) {
      final albums = DemoData.albums();
      setState(() {
        _albums = albums;
        _songs = [for (final a in albums) ...a.songs];
        _favoriteIds
          ..clear()
          ..addAll(DemoData.favoriteIds(albums));
        _loading = false;
      });
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final songs = await R2Service().fetchLibrary();
      if (!mounted) return;
      setState(() {
        _songs = songs;
        _albums = Album.groupByArtist(songs);
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = '$e';
        _loading = false;
      });
    }
  }

  Future<void> _openUpload() async {
    final artists = _albums.map((a) => a.artist).toSet().toList();
    final newSong = await Navigator.push<Song>(
      context,
      MaterialPageRoute(
        builder: (_) => UploadScreen(existingArtists: artists),
      ),
    );
    if (newSong != null) {
      setState(() {
        _songs.add(newSong);
        if (!kDemoMode) _albums = Album.groupByArtist(_songs);
      });
    }
  }

  void _toggleFavorite(Song song) {
    setState(() {
      if (!_favoriteIds.remove(song.id)) _favoriteIds.add(song.id);
    });
  }

  // TODO: sambungkan ke PlayerController.play(song, queue)
  void _onPlay(Song song, List<Song> queue) {
    setState(() => _playingId = song.id);
  }

  Widget _buildBody() {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_error!, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: _loadLibrary,
              child: const Text('Coba lagi'),
            ),
          ],
        ),
      );
    }

    return IndexedStack(
      index: _tab,
      children: [
        SongFoldersScreen(
          songs: _songs,
          favoriteIds: _favoriteIds,
          playingId: _playingId,
          onPlay: _onPlay,
          onToggleFavorite: _toggleFavorite,
        ),
        AlbumsScreen(
          albums: _albums,
          playingId: _playingId,
          favoriteIds: _favoriteIds,
          onPlay: _onPlay,
          onToggleFavorite: _toggleFavorite,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final playing = _songs.where((s) => s.id == _playingId).firstOrNull;

    return Scaffold(
      appBar: AppBar(title: const Text('Musikku')),
      body: _buildBody(),
      bottomNavigationBar: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // TODO: ganti dengan MiniPlayer kalau player sudah tersambung
            if (playing != null)
              Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                color: Theme.of(context).colorScheme.surfaceContainerHigh,
                child: Row(
                  children: [
                    const Icon(Icons.music_note),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        playing.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: FloatingNavBar(
                selectedIndex: _tab,
                onTab: (i) => setState(() => _tab = i),
                onAdd: _openUpload,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
