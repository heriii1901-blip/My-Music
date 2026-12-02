import 'package:flutter/material.dart';
import '../models/song.dart';

class SongTile extends StatelessWidget {
  final Song song;
  final bool isPlaying;
  final bool selectionMode;
  final bool selected;
  final VoidCallback onTap;
  final bool showArtist; // true = tampilkan nama artis di bawah judul
  final bool isFavorite;
  final VoidCallback? onFavorite; // null = tombol hati disembunyikan

  const SongTile({
    super.key,
    required this.song,
    required this.isPlaying,
    required this.onTap,
    this.selectionMode = false,
    this.selected = false,
    this.showArtist = false,
    this.isFavorite = false,
    this.onFavorite,
  });

  String _formatDuration(int ms) {
    final total = Duration(milliseconds: ms);
    final m = total.inMinutes;
    final s = (total.inSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final cached = song.localCachePath != null;
    final color = Theme.of(context).colorScheme;

    return ListTile(
      onTap: onTap,
      selected: isPlaying,
      // Kiri: cover lagu. Kalau belum ada, pakai placeholder.
      leading: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: song.coverBytes != null
            ? Image.memory(
                song.coverBytes!,
                width: 48,
                height: 48,
                fit: BoxFit.cover,
              )
            : Container(
                width: 48,
                height: 48,
                color: color.surfaceContainerHighest,
                child: Icon(Icons.music_note, color: color.outline),
              ),
      ),
      title: Text(
        song.title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      subtitle: Row(
        children: [
          // Penanda kecil lagu yang di-pin. Hapus blok if ini kalau gak mau.
          if (song.isPinned) ...[
            Icon(Icons.push_pin, size: 14, color: color.primary),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              showArtist
                  ? '${song.artist} • ${_formatDuration(song.durationMs)}'
                  : _formatDuration(song.durationMs),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
      // Kanan: kotak centang saat mode pilih, selain itu ceklis cache + hati.
      trailing: selectionMode
          ? Checkbox(
              value: selected,
              onChanged: (_) => onTap(),
            )
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (cached)
                  const Icon(Icons.check_circle, color: Colors.greenAccent),
                if (onFavorite != null)
                  IconButton(
                    icon: Icon(
                      isFavorite ? Icons.favorite : Icons.favorite_border,
                      color: isFavorite ? Colors.pinkAccent : color.outline,
                    ),
                    onPressed: onFavorite,
                  ),
              ],
            ),
    );
  }
}
