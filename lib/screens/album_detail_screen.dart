import 'package:flutter/material.dart';
import '../models/album.dart';
import '../models/song.dart';
import '../widgets/generated_cover.dart';
import '../widgets/now_playing_bar.dart';
import '../widgets/song_tile.dart';

class AlbumDetailScreen extends StatefulWidget {
  final Album album;
  final String? playingId;
  final Set<String> favoriteIds; // sama dengan milik HomeScreen
  final void Function(Song song, List<Song> queue) onPlay;
  final void Function(Song song) onToggleFavorite;

  const AlbumDetailScreen({
    super.key,
    required this.album,
    required this.playingId,
    required this.favoriteIds,
    required this.onPlay,
    required this.onToggleFavorite,
  });

  @override
  State<AlbumDetailScreen> createState() => _AlbumDetailScreenState();
}

class _AlbumDetailScreenState extends State<AlbumDetailScreen> {
  String? _playingId;

  @override
  void initState() {
    super.initState();
    _playingId = widget.playingId;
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
                        '${a.songs.length} lagu',
                        style: TextStyle(fontSize: 12, color: outline),
                      ),
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        onPressed: () {
                          setState(() => _playingId = a.songs.first.id);
                          widget.onPlay(a.songs.first, a.songs);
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
          for (final song in a.songs)
            SongTile(
              song: song,
              coverTitle: a.name,
              isPlaying: song.id == _playingId,
              isFavorite: widget.favoriteIds.contains(song.id),
              onTap: () {
                setState(() => _playingId = song.id);
                widget.onPlay(song, a.songs);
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
