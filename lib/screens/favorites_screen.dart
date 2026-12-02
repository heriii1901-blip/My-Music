import 'package:flutter/material.dart';
import '../models/song.dart';
import '../widgets/song_tile.dart';

// Menu kiri: lagu favorit (yang ditandai hati).
class FavoritesScreen extends StatelessWidget {
  final List<Song> songs; // sudah disaring: cuma lagu favorit
  final String? playingId;
  final void Function(Song song, List<Song> queue) onPlay;
  final void Function(Song song) onToggleFavorite;

  const FavoritesScreen({
    super.key,
    required this.songs,
    required this.playingId,
    required this.onPlay,
    required this.onToggleFavorite,
  });

  @override
  Widget build(BuildContext context) {
    if (songs.isEmpty) {
      final outline = Theme.of(context).colorScheme.outline;
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.favorite_border, size: 48, color: outline),
            const SizedBox(height: 12),
            const Text('Belum ada lagu favorit'),
            const SizedBox(height: 4),
            Text(
              'Ketuk hati di lagu mana pun buat nambah ke sini',
              style: TextStyle(fontSize: 12, color: outline),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      itemCount: songs.length,
      itemBuilder: (context, i) {
        final song = songs[i];
        return SongTile(
          song: song,
          showArtist: true,
          isFavorite: true,
          isPlaying: song.id == playingId,
          onTap: () => onPlay(song, songs),
          onFavorite: () => onToggleFavorite(song),
        );
      },
    );
  }
}
