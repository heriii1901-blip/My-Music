import 'package:flutter/material.dart';
import '../player/player_controller.dart';
import '../services/duration_fixer.dart';
import 'scrub_bar.dart';
import 'ticker_text.dart';
import 'vinyl_disc.dart';

/// Kartu pemutar mengambang di bawah layar.
/// Kiri: piringan muter. Kanan: judul (satu baris, geser kalau panjang),
/// di bawahnya bar progres yang bisa digeser, lalu tombol prev / play-pause / next.
/// Kalau belum ada lagu yang diputar, kartu ini hilang.
class NowPlayingBar extends StatelessWidget {
  const NowPlayingBar({super.key});

  static const _barColor = Color(0xFF232227);

  @override
  Widget build(BuildContext context) {
    final player = appPlayer;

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
              : SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(8, 6, 12, 6),
                      decoration: BoxDecoration(
                        color: _barColor,
                        borderRadius: BorderRadius.circular(18),
                        border:
                            Border.all(color: Colors.white.withOpacity(0.08)),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.4),
                            blurRadius: 14,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          VinylDisc(
                            song: song,
                            spinning: player.playing,
                            size: 64,
                            holeColor: _barColor,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Judul saja, satu baris, geser kalau panjang
                                TickerText(
                                  key: ValueKey(song.id),
                                  text: song.title,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                // Bar progres bisa digeser (ala TikTok)
                                ValueListenableBuilder<Map<String, int>>(
                                  valueListenable: DurationFixer.fixed,
                                  builder: (context, fixed, _) =>
                                      StreamBuilder<Duration?>(
                                    stream: player.player.durationStream,
                                    builder: (_, snap) {
                                      final real =
                                          snap.data?.inMilliseconds ?? 0;
                                      return ScrubBar(
                                        progress: player.progress,
                                        totalMs: real > 0
                                            ? real
                                            : (fixed[song.id] ??
                                                song.durationMs),
                                        onSeek: player.seek,
                                      );
                                    },
                                  ),
                                ),
                                // [ prev  play/pause  next ]
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    _btn(Icons.skip_previous_rounded, 24,
                                        player.previous),
                                    const SizedBox(width: 8),
                                    _btn(
                                      player.playing
                                          ? Icons.pause_rounded
                                          : Icons.play_arrow_rounded,
                                      30,
                                      player.toggle,
                                    ),
                                    const SizedBox(width: 8),
                                    _btn(Icons.skip_next_rounded, 24,
                                        player.next),
                                  ],
                                ),
                              ],
                            ),
                          ),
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
      constraints: const BoxConstraints(minWidth: 36, minHeight: 28),
      icon: Icon(icon),
      onPressed: onTap,
    );
  }
}
