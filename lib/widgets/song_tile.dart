import 'package:flutter/material.dart';
import '../models/song.dart';
import '../services/duration_fixer.dart';
import 'generated_cover.dart';

class SongTile extends StatelessWidget {
  final Song song;
  final bool isPlaying;
  final bool selectionMode;
  final bool selected;
  final VoidCallback onTap;
  final bool showArtist; // true = tampilkan nama artis di bawah judul
  final bool isFavorite;
  final VoidCallback? onFavorite; // null = tombol hati disembunyikan
  final String? coverTitle; // judul buat cover otomatis (default: judul lagu)
  final Widget? menu; // menu titik tiga (edit / pindah / hapus), opsional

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
    this.coverTitle,
    this.menu,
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
      // Kiri: cover lagu. Kalau belum ada, cover otomatis dari judul.
      leading: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: SizedBox(
          width: 48,
          height: 48,
          child: song.coverBytes != null
              ? Image.memory(song.coverBytes!, fit: BoxFit.cover)
              : GeneratedCover(title: coverTitle ?? song.title),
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
            child: ValueListenableBuilder<Map<String, int>>(
              valueListenable: DurationFixer.fixed,
              builder: (context, fixed, _) {
                final ms = fixed[song.id] ?? song.durationMs;
                return Text(
                  showArtist
                      ? '${song.artist} • ${_formatDuration(ms)}'
                      : _formatDuration(ms),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                );
              },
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
                if (menu != null) menu!,
              ],
            ),
    );
  }
}
