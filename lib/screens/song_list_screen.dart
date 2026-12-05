import 'package:flutter/material.dart';
import '../models/song.dart';
import '../widgets/now_playing_bar.dart';
import '../widgets/song_tile.dart';

enum SongFolder { favorit, download }

class SongListScreen extends StatefulWidget {
  final SongFolder folder;
  final List<Song> allSongs;
  final Set<String> favoriteIds; // sama dengan milik HomeScreen
  final String? playingId;
  final void Function(Song song, List<Song> queue) onPlay;
  final void Function(Song song) onToggleFavorite;

  const SongListScreen({
    super.key,
    required this.folder,
    required this.allSongs,
    required this.favoriteIds,
    required this.playingId,
    required this.onPlay,
    required this.onToggleFavorite,
  });

  @override
  State<SongListScreen> createState() => _SongListScreenState();
}

class _SongListScreenState extends State<SongListScreen> {
  String? _playingId;

  @override
  void initState() {
    super.initState();
    _playingId = widget.playingId;
  }

  @override
  Widget build(BuildContext context) {
    final isFav = widget.folder == SongFolder.favorit;
    final outline = Theme.of(context).colorScheme.outline;

    // Favorit = streaming online, Download = tersimpan di HP (offline)
    final songs = widget.allSongs
        .where((s) =>
            isFav ? widget.favoriteIds.contains(s.id) : s.localCachePath != null)
        .toList();

    return Scaffold(
      appBar: AppBar(title: Text(isFav ? 'Favorit' : 'Download')),
      bottomNavigationBar: const NowPlayingBar(),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                isFav
                    ? 'Diputar lewat streaming, butuh internet'
                    : 'Tersimpan di dalam app, bisa diputar tanpa internet. Hilang kalau app dihapus',
                style: TextStyle(fontSize: 12, color: outline),
              ),
            ),
          ),
          Expanded(
            child: songs.isEmpty
                ? Center(
                    child: Text(isFav
                        ? 'Belum ada lagu favorit'
                        : 'Belum ada lagu yang di-download'),
                  )
                : ListView.builder(
                    itemCount: songs.length,
                    itemBuilder: (context, i) {
                      final song = songs[i];
                      return SongTile(
                        song: song,
                        showArtist: true,
                        isPlaying: song.id == _playingId,
                        isFavorite: widget.favoriteIds.contains(song.id),
                        onTap: () {
                          setState(() => _playingId = song.id);
                          widget.onPlay(song, songs);
                        },
                        onFavorite: () {
                          widget.onToggleFavorite(song);
                          setState(() {});
                        },
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
