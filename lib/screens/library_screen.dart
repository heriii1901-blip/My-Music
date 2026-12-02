import 'package:flutter/material.dart';
import '../models/artist_group.dart';
import '../models/song.dart';
import 'group_screen.dart';

// Menu kanan: daftar grup (artis). Ada kolom cari di atas.
// Ketuk grup -> halaman isi lagunya.
class LibraryScreen extends StatefulWidget {
  final List<Song> songs;
  final String? playingId;
  final Set<String> favoriteIds;
  final void Function(Song song, List<Song> queue) onPlay;
  final void Function(Song song) onToggleFavorite;

  const LibraryScreen({
    super.key,
    required this.songs,
    required this.playingId,
    required this.favoriteIds,
    required this.onPlay,
    required this.onToggleFavorite,
  });

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme;
    final q = _query.trim().toLowerCase();

    // Cocok kalau nama grup atau salah satu judul lagunya mengandung kata cari
    final groups = ArtistGroup.from(widget.songs).where((g) {
      if (q.isEmpty) return true;
      return g.name.toLowerCase().contains(q) ||
          g.songs.any((s) => s.title.toLowerCase().contains(q));
    }).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: TextField(
            onChanged: (v) => setState(() => _query = v),
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search),
              hintText: 'Cari grup atau lagu',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
        Expanded(
          child: groups.isEmpty
              ? Center(
                  child: Text(widget.songs.isEmpty
                      ? 'Belum ada lagu. Ketuk + buat tambah.'
                      : 'Tidak ketemu'),
                )
              : ListView.builder(
                  itemCount: groups.length,
                  itemBuilder: (context, i) {
                    final g = groups[i];
                    final cover = g.coverSong?.coverBytes;
                    return ListTile(
                      leading: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: cover != null
                            ? Image.memory(cover,
                                width: 56, height: 56, fit: BoxFit.cover)
                            : Container(
                                width: 56,
                                height: 56,
                                color: color.surfaceContainerHighest,
                                child: Icon(Icons.person, color: color.outline),
                              ),
                      ),
                      title: Text(
                        g.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text('${g.songs.length} lagu'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => GroupScreen(
                            group: g,
                            playingId: widget.playingId,
                            favoriteIds: widget.favoriteIds,
                            onPlay: widget.onPlay,
                            onToggleFavorite: widget.onToggleFavorite,
                          ),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
