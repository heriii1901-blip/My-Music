import 'package:flutter/material.dart';
import '../models/song.dart';
import 'song_list_screen.dart';

// Menu kiri: daftar folder lagu (Favorit & Download), belum langsung daftar lagu.
class SongFoldersScreen extends StatelessWidget {
  final List<Song> songs;
  final Set<String> favoriteIds;
  final String? playingId;
  final void Function(Song song, List<Song> queue) onPlay;
  final void Function(Song song) onToggleFavorite;

  const SongFoldersScreen({
    super.key,
    required this.songs,
    required this.favoriteIds,
    required this.playingId,
    required this.onPlay,
    required this.onToggleFavorite,
  });

  void _open(BuildContext context, SongFolder folder) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SongListScreen(
          folder: folder,
          allSongs: songs,
          favoriteIds: favoriteIds,
          playingId: playingId,
          onPlay: onPlay,
          onToggleFavorite: onToggleFavorite,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final favCount = songs.where((s) => favoriteIds.contains(s.id)).length;
    final downCount = songs.where((s) => s.localCachePath != null).length;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _FolderTile(
          icon: Icons.favorite,
          colors: const [Color(0xFFFF5C93), Color(0xFF7C5CFF)],
          title: 'Favorit',
          subtitle: '$favCount lagu • streaming online',
          onTap: () => _open(context, SongFolder.favorit),
        ),
        const SizedBox(height: 12),
        _FolderTile(
          icon: Icons.download_done_rounded,
          colors: const [Color(0xFF2DD4BF), Color(0xFF3B82F6)],
          title: 'Download',
          subtitle: '$downCount lagu • bisa diputar offline',
          onTap: () => _open(context, SongFolder.download),
        ),
      ],
    );
  }
}

class _FolderTile extends StatelessWidget {
  final IconData icon;
  final List<Color> colors;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _FolderTile({
    required this.icon,
    required this.colors,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme;

    return Material(
      color: color.surfaceContainer,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: colors,
                  ),
                ),
                child: Icon(icon, color: Colors.white, size: 30),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(fontSize: 12, color: color.outline),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: color.outline),
            ],
          ),
        ),
      ),
    );
  }
}
