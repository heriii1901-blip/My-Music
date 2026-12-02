import 'package:flutter/material.dart';
import '../models/artist_group.dart';
import '../models/song.dart';
import '../services/r2_service.dart';
import '../widgets/floating_nav_bar.dart';
import 'favorites_screen.dart';
import 'library_screen.dart';
import 'upload_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Song> _songs = [];
  // TODO: simpan favorit permanen (mis. shared_preferences), sekarang hilang saat app ditutup
  final Set<String> _favoriteIds = {};
  bool _loading = true;
  String? _error;
  String? _playingId;
  int _tab = 1; // 0 = lagu (favorit), 1 = list grup

  @override
  void initState() {
    super.initState();
    _loadLibrary();
  }

  Future<void> _loadLibrary() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final songs = await R2Service().fetchLibrary();
      if (!mounted) return;
      setState(() {
        _songs = songs;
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
    final artists = ArtistGroup.from(_songs).map((g) => g.name).toList();
    final newSong = await Navigator.push<Song>(
      context,
      MaterialPageRoute(
        builder: (_) => UploadScreen(existingArtists: artists),
      ),
    );
    if (newSong != null) setState(() => _songs.add(newSong));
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

    final favorites =
        _songs.where((s) => _favoriteIds.contains(s.id)).toList();

    return IndexedStack(
      index: _tab,
      children: [
        FavoritesScreen(
          songs: favorites,
          playingId: _playingId,
          onPlay: _onPlay,
          onToggleFavorite: _toggleFavorite,
        ),
        LibraryScreen(
          songs: _songs,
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
