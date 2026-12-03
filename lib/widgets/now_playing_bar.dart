import 'package:flutter/material.dart';
import '../player/fake_player.dart';
import 'ticker_text.dart';
import 'vinyl_disc.dart';

/// Kartu pemutar mengambang di bawah layar.
/// Kiri: piringan muter. Kanan: judul (satu baris, geser kalau panjang),
/// di bawahnya bar progres, lalu tombol prev / play-pause / next.
/// Kalau belum ada lagu yang diputar, kartu ini hilang.
class NowPlayingBar extends StatelessWidget {
  const NowPlayingBar({super.key});

  static const _barColor = Color(0xFF232227);

  static String _fmt(int ms) {
    final d = Duration(milliseconds: ms);
    final s = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '${d.inMinutes}:$s';
  }

  @override
  Widget build(BuildContext context) {
    final player = fakePlayer;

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
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                    child: Container(
                      padding: const EdgeInsets.all(10),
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
                            size: 76,
                            holeColor: _barColor,
                          ),
                          const SizedBox(width: 14),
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
                                const SizedBox(height: 8),
                                // Bar progres + waktu
                                ValueListenableBuilder<double>(
                                  valueListenable: player.progress,
                                  builder: (_, v, __) {
                                    final total = song.durationMs;
                                    final pos = (v * total).round();
                                    final small = TextStyle(
                                      fontSize: 10,
                                      color: Colors.white.withOpacity(0.55),
                                    );
                                    return Row(
                                      children: [
                                        Text(_fmt(pos), style: small),
                                        const SizedBox(width: 6),
                                        Expanded(
                                          child: ClipRRect(
                                            borderRadius:
                                                BorderRadius.circular(2),
                                            child: LinearProgressIndicator(
                                              value: v.clamp(0.0, 1.0),
                                              minHeight: 3,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        Text(_fmt(total), style: small),
                                      ],
                                    );
                                  },
                                ),
                                const SizedBox(height: 2),
                                // [ prev  play/pause  next ]
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    _btn(Icons.skip_previous_rounded, 28,
                                        player.previous),
                                    const SizedBox(width: 6),
                                    _btn(
                                      player.playing
                                          ? Icons.pause_rounded
                                          : Icons.play_arrow_rounded,
                                      36,
                                      player.toggle,
                                    ),
                                    const SizedBox(width: 6),
                                    _btn(Icons.skip_next_rounded, 28,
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
      constraints: const BoxConstraints(minWidth: 40, minHeight: 36),
      icon: Icon(icon),
      onPressed: onTap,
    );
  }
}
