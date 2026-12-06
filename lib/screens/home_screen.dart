import 'package:flutter/material.dart';
import '../data/demo_data.dart';
import '../models/album.dart';
import '../models/song.dart';
import '../player/player_controller.dart';
import '../services/download_service.dart';
import '../services/duration_fixer.dart';
import '../services/notif_art.dart';
import '../services/r2_service.dart';
import '../widgets/floating_nav_bar.dart';
import '../widgets/now_playing_bar.dart';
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
  PlayerController get _player => appPlayer;
  String? get _playingId => _player.current?.id;
  int _tab = 1; // 0 = lagu (folder), 1 = album

  @override
  void initState() {
    super.initState();
    // Rebuild cuma saat lagu ganti / play-pause (progres punya notifier sendiri)
    _player.onDuration = _fixDuration;
    _player.addListener(() {
      if (mounted) setState(() {});
    });
    _loadLibrary();
  }

  @override
  void dispose() {
    super.dispose();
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
    final dl = DownloadService.instance;
    await dl.init(); // baca daftar lagu yang sudah di-download
    try {
      final fetched = await R2Service()
          .fetchLibrary()
          .timeout(const Duration(seconds: 20));
      if (!mounted) return;
      final songs = dl.attach(fetched); // tandai yang sudah di-download
      setState(() {
        _songs = songs;
        _albums = Album.groupByArtist(songs);
        _loading = false;
      });
      NotifArt.warmUp(songs);
      DurationFixer.checkAll(songs); // benerin durasi lagu lama di latar belakang
    } catch (e) {
      if (!mounted) return;
      final offline = dl.savedSongs();
      if (offline.isNotEmpty) {
        // Gak ada internet -> tampilkan lagu yang sudah di-download aja
        setState(() {
          _songs = offline;
          _albums = Album.groupByArtist(offline);
          _loading = false;
        });
        NotifArt.warmUp(offline);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Offline: cuma lagu yang sudah di-download'),
          ),
        );
        return;
      }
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

  // Durasi di R2 bisa salah (hasil baca metadata). Begitu pemutar tahu durasi
  // aslinya, perbaiki di list lalu simpan ke R2.
  final Set<String> _fixedDurations = {};

  void _fixDuration(String id, int realMs) {
    if (kDemoMode || realMs <= 0 || _fixedDurations.contains(id)) return;
    final i = _songs.indexWhere((s) => s.id == id);
    if (i == -1) return;
    if ((_songs[i].durationMs - realMs).abs() < 2000) return; // sudah benar
    _fixedDurations.add(id);
    DurationFixer.set(id, realMs); // list & bar pemutar langsung ikut berubah
    setState(() {
      _songs[i] = _songs[i].copyWith(durationMs: realMs);
      _albums = Album.groupByArtist(_songs);
    });
    R2Service().updateDuration(id, realMs);
  }

  void _toggleFavorite(Song song) {
    setState(() {
      if (!_favoriteIds.remove(song.id)) _favoriteIds.add(song.id);
    });
  }

  // Ubah satu lagu di list lalu susun ulang album.
  void _applyChange(String id, Song Function(Song) change) {
    if (!mounted) return;
    final i = _songs.indexWhere((s) => s.id == id);
    if (i == -1) return;
    setState(() {
      _songs[i] = change(_songs[i]);
      if (!kDemoMode) _albums = Album.groupByArtist(_songs);
    });
  }

  Future<String?> _downloadSong(Song song) async {
    if (kDemoMode) return 'Download tidak tersedia di mode contoh';
    final err = await DownloadService.instance.download(song);
    if (err != null) return err;
    _applyChange(
      song.id,
      (s) => s.copyWith(
        localCachePath: DownloadService.instance.pathOf(song.id),
      ),
    );
    return null;
  }

  Future<void> _removeDownload(Song song) async {
    await DownloadService.instance.remove(song.id);
    _applyChange(song.id, (s) => s.copyWith(clearLocalPath: true));
  }

  // Tiga fungsi ini return null kalau sukses, atau pesan error.
  Future<String?> _renameSong(Song song, String newTitle) async {
    try {
      if (!kDemoMode) await R2Service().updateInfo(song.id, title: newTitle);
    } catch (e) {
      return '$e';
    }
    DownloadService.instance.updateInfo(song.id, title: newTitle);
    _applyChange(song.id, (s) => s.copyWith(title: newTitle));
    return null;
  }

  Future<String?> _moveSong(Song song, String newArtist) async {
    try {
      if (!kDemoMode) await R2Service().updateInfo(song.id, artist: newArtist);
    } catch (e) {
      return '$e';
    }
    DownloadService.instance.updateInfo(song.id, artist: newArtist);
    _applyChange(song.id, (s) => s.copyWith(artist: newArtist));
    return null;
  }

  Future<String?> _deleteSong(Song song) async {
    try {
      if (!kDemoMode) await R2Service().deleteSong(song.id);
    } catch (e) {
      return '$e';
    }
    await DownloadService.instance.remove(song.id);
    await _player.stopIf(song.id);
    if (!mounted) return null;
    setState(() {
      _songs.removeWhere((s) => s.id == song.id);
      _favoriteIds.remove(song.id);
      if (!kDemoMode) _albums = Album.groupByArtist(_songs);
    });
    return null;
  }

  Future<void> _onPlay(Song song, List<Song> queue) async {
    // Lagu yang sama diklik lagi -> play/pause
    if (_player.current?.id == song.id) {
      await _player.toggle();
      return;
    }
    final err = await _player.play(song, queue);
    if (err != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(err)),
      );
    }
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
          onRename: _renameSong,
          onMove: _moveSong,
          onDelete: _deleteSong,
          onDownload: _downloadSong,
          onRemoveDownload: _removeDownload,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Musikku')),
      body: _buildBody(),
      bottomNavigationBar: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const NowPlayingBar(),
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
