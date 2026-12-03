import 'package:flutter/material.dart';
import '../player/fake_player.dart';
import 'marquee_text.dart';
import 'vinyl_disc.dart';

/// Bar "lagi diputar" di bagian bawah: piringan muter di kiri,
/// judul + artis + progres di tengah, prev/play/next di kanan.
/// Kalau belum ada lagu yang diputar, bar ini hilang.
class NowPlayingBar extends StatelessWidget {
  final FakePlayer player;

  const NowPlayingBar({super.key, required this.player});

  static const _barColor = Color(0xFF232227);

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: player,
      builder: (context, _) {
        final song = player.current;
        return AnimatedSize(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
          alignment: Alignment.bottomCenter,
          child: song == null
              ? const SizedBox(width: double.infinity)
              : Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  child: Material(
                    color: _barColor,
                    elevation: 4,
                    borderRadius: BorderRadius.circular(22),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(10, 8, 6, 8),
                      child: Row(
                        children: [
                          VinylDisc(
                            song: song,
                            spinning: player.playing,
                            size: 56,
                            holeColor: _barColor,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                MarqueeText(
                                  text: song.title,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w600),
                                ),
                                Text(
                                  song.artist,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.white.withOpacity(0.55),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                ValueListenableBuilder<double>(
                                  valueListenable: player.progress,
                                  builder: (_, v, __) => ClipRRect(
                                    borderRadius: BorderRadius.circular(2),
                                    child: LinearProgressIndicator(
                                      value: v.clamp(0.0, 1.0),
                                      minHeight: 3,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 4),
                          _btn(Icons.skip_previous_rounded, 26, player.previous),
                          _btn(
                            player.playing
                                ? Icons.pause_rounded
                                : Icons.play_arrow_rounded,
                            32,
                            player.toggle,
                          ),
                          _btn(Icons.skip_next_rounded, 26, player.next),
                        ],
                      ),
                    ),
                  ),
                ),
        );
      },
    );
  }

  Widget _btn(IconData icon, double size, VoidCallback onTap) {
    return IconButton(
      iconSize: size,
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(minWidth: 38, minHeight: 38),
      icon: Icon(icon),
      onPressed: onTap,
    );
  }
}
