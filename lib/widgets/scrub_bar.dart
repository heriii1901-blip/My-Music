import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// Bar progres ala TikTok: tipis saat diam, menebal + muncul titik saat
/// disentuh. Sentuh/geser di mana saja pada bar buat lompat ke posisi itu;
/// lagu baru pindah posisi saat jari diangkat. Waktu di kiri ikut berubah
/// selama digeser.
class ScrubBar extends StatefulWidget {
  final ValueListenable<double> progress; // 0.0 - 1.0
  final int totalMs;
  final ValueChanged<double> onSeek; // dipanggil saat jari diangkat (0.0 - 1.0)

  const ScrubBar({
    super.key,
    required this.progress,
    required this.totalMs,
    required this.onSeek,
  });

  @override
  State<ScrubBar> createState() => _ScrubBarState();
}

class _ScrubBarState extends State<ScrubBar> {
  double? _drag; // posisi sementara selama jari menempel

  static String _fmt(int ms) {
    final d = Duration(milliseconds: ms);
    final s = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '${d.inMinutes}:$s';
  }

  double _frac(double dx, double w) => w <= 0 ? 0 : (dx / w).clamp(0.0, 1.0);

  @override
  Widget build(BuildContext context) {
    final small = TextStyle(
      fontSize: 10,
      color: Colors.white.withOpacity(0.6),
    );

    return ValueListenableBuilder<double>(
      valueListenable: widget.progress,
      builder: (_, v, __) {
        final value = (_drag ?? v).clamp(0.0, 1.0);
        final dragging = _drag != null;
        final trackH = dragging ? 7.0 : 3.0;

        return Row(
          children: [
            Text(_fmt((value * widget.totalMs).round()), style: small),
            const SizedBox(width: 8),
            Expanded(
              child: LayoutBuilder(
                builder: (context, box) {
                  final w = box.maxWidth;
                  return Listener(
                    behavior: HitTestBehavior.opaque,
                    onPointerDown: (e) =>
                        setState(() => _drag = _frac(e.localPosition.dx, w)),
                    onPointerMove: (e) =>
                        setState(() => _drag = _frac(e.localPosition.dx, w)),
                    onPointerUp: (e) {
                      final f = _frac(e.localPosition.dx, w);
                      setState(() => _drag = null);
                      widget.onSeek(f);
                    },
                    onPointerCancel: (_) => setState(() => _drag = null),
                    child: SizedBox(
                      height: 24, // area sentuh lebih tinggi dari garisnya
                      child: Stack(
                        alignment: Alignment.centerLeft,
                        clipBehavior: Clip.none,
                        children: [
                          SizedBox(
                            width: double.infinity,
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 120),
                              height: trackH,
                              clipBehavior: Clip.antiAlias,
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.22),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Align(
                                alignment: Alignment.centerLeft,
                                child: FractionallySizedBox(
                                  widthFactor: value,
                                  heightFactor: 1,
                                  child: const ColoredBox(color: Colors.white),
                                ),
                              ),
                            ),
                          ),
                          // Titik penanda, cuma muncul saat digeser
                          Positioned(
                            left: w * value - 6,
                            top: 6,
                            child: AnimatedScale(
                              scale: dragging ? 1 : 0,
                              duration: const Duration(milliseconds: 120),
                              child: Container(
                                width: 12,
                                height: 12,
                                decoration: const BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(width: 8),
            Text(_fmt(widget.totalMs), style: small),
          ],
        );
      },
    );
  }
}
