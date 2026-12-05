import 'package:flutter/material.dart';
import '../models/album.dart';
import '../models/song.dart';
import '../widgets/album_cover.dart';
import 'album_detail_screen.dart';

// Menu kanan: grid album persegi, 3 per baris. Ada kolom cari di atas.
class AlbumsScreen extends StatefulWidget {
  final List<Album> albums;
  final String? playingId;
  final Set<String> favoriteIds;
  final void Function(Song song, List<Song> queue) onPlay;
  final void Function(Song song) onToggleFavorite;
  final SongAction onRename;
  final SongAction onMove;
  final Future<String?> Function(Song song) onDelete;
  final Future<String?> Function(Song song) onDownload;
  final Future<void> Function(Song song) onRemoveDownload;

  const AlbumsScreen({
    super.key,
    required this.albums,
    required this.playingId,
    required this.favoriteIds,
    required this.onPlay,
    required this.onToggleFavorite,
    required this.onRename,
    required this.onMove,
    required this.onDelete,
    required this.onDownload,
    required this.onRemoveDownload,
  });

  @override
  State<AlbumsScreen> createState() => _AlbumsScreenState();
}

class _AlbumsScreenState extends State<AlbumsScreen> {
  String _query = '';

  void _openAlbum(Album album) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AlbumDetailScreen(
          album: album,
          playingId: widget.playingId,
          favoriteIds: widget.favoriteIds,
          onPlay: widget.onPlay,
          onToggleFavorite: widget.onToggleFavorite,
          allArtists: widget.albums.map((a) => a.artist).toSet().toList(),
          onRename: widget.onRename,
          onMove: widget.onMove,
          onDelete: widget.onDelete,
          onDownload: widget.onDownload,
          onRemoveDownload: widget.onRemoveDownload,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final q = _query.trim().toLowerCase();

    // Cocok kalau nama album, nama artis, atau salah satu judul lagunya cocok
    final albums = widget.albums.where((a) {
      if (q.isEmpty) return true;
      return a.name.toLowerCase().contains(q) ||
          a.artist.toLowerCase().contains(q) ||
          a.songs.any((s) => s.title.toLowerCase().contains(q));
    }).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: SizedBox(
            height: 40,
            child: TextField(
              onChanged: (v) => setState(() => _query = v),
              textAlignVertical: TextAlignVertical.center,
              style: const TextStyle(fontSize: 14),
              decoration: InputDecoration(
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                prefixIcon: const Icon(Icons.search, size: 20),
                prefixIconConstraints:
                    const BoxConstraints(minWidth: 40, minHeight: 40),
                hintText: 'Cari album, artis, atau lagu',
                hintStyle: const TextStyle(fontSize: 14),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        ),
        Expanded(
          child: albums.isEmpty
              ? Center(
                  child: Text(widget.albums.isEmpty
                      ? 'Belum ada album. Ketuk + buat tambah lagu.'
                      : 'Tidak ketemu'),
                )
              : LayoutBuilder(
                  builder: (context, box) {
                    const pad = 16.0;
                    const gap = 12.0;
                    final tileW = (box.maxWidth - pad * 2 - gap * 2) / 3;
                    return GridView.builder(
                      padding: const EdgeInsets.fromLTRB(pad, 4, pad, 16),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 3,
                        crossAxisSpacing: gap,
                        mainAxisSpacing: 16,
                        mainAxisExtent: tileW + 52, // kotak persegi + teks
                      ),
                      itemCount: albums.length,
                      itemBuilder: (context, i) {
                        final album = albums[i];
                        return _AlbumTile(
                          album: album,
                          onOpen: () => _openAlbum(album),
                          onPlay: () =>
                              widget.onPlay(album.songs.first, album.songs),
                        );
                      },
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class _AlbumTile extends StatelessWidget {
  final Album album;
  final VoidCallback onOpen;
  final VoidCallback onPlay;

  const _AlbumTile({
    required this.album,
    required this.onOpen,
    required this.onPlay,
  });

  @override
  Widget build(BuildContext context) {
    final outline = Theme.of(context).colorScheme.outline;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onOpen,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AspectRatio(
            aspectRatio: 1,
            child: LayoutBuilder(
              builder: (context, box) {
                final btn = (box.maxWidth * 0.26).clamp(30.0, 44.0).toDouble();
                return Stack(
                  fit: StackFit.expand,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: AlbumCover(album: album),
                    ),
                    // Tombol play di kanan bawah cover
                    Positioned(
                      right: 8,
                      bottom: 8,
                      child: GestureDetector(
                        onTap: onPlay,
                        child: Container(
                          width: btn,
                          height: btn,
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            color: Color(0xFF7C5CFF),
                            boxShadow: [
                              BoxShadow(color: Colors.black38, blurRadius: 8),
                            ],
                          ),
                          child: Icon(
                            Icons.play_arrow_rounded,
                            color: Colors.white,
                            size: btn * 0.7,
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          Text(
            album.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          ),
          Text(
            album.artist,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 11, color: outline),
          ),
        ],
      ),
    );
  }
}
