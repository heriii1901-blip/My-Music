import 'dart:math';
import 'package:flutter/material.dart';
import '../models/song.dart';
import 'generated_cover.dart';

/// Piringan hitam ala jadul: cover lagu di tengah (bentuk bulat) dengan
/// cincin emas, alur hitam di sekelilingnya, berputar saat [spinning] = true.
/// Begitu [spinning] jadi false, putarannya berhenti di posisi itu juga
/// dan lanjut dari situ waktu diputar lagi.
class VinylDisc extends StatefulWidget {
  final Song song;
  final bool spinning;
  final double size;
  final Color holeColor; // warna lubang tengah = warna latar di belakang disc

  const VinylDisc({
    super.key,
    required this.song,
    required this.spinning,
    this.size = 56,
    this.holeColor = const Color(0xFF232227),
  });

  @override
  State<VinylDisc> createState() => _VinylDiscState();
}

class _VinylDiscState extends State<VinylDisc>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 6), // 1 putaran penuh = 6 detik
  );

  @override
  void initState() {
    super.initState();
    if (widget.spinning) _c.repeat();
  }

  @override
  void didUpdateWidget(VinylDisc old) {
    super.didUpdateWidget(old);
    if (widget.spinning && !_c.isAnimating) {
      _c.repeat(); // lanjut dari sudut terakhir
    } else if (!widget.spinning && _c.isAnimating) {
      _c.stop(); // berhenti detik itu juga
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.size;
    final labelSize = s * 0.56;
    final song = widget.song;

    return RotationTransition(
      turns: _c,
      child: SizedBox(
        width: s,
        height: s,
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Badan piringan + alur
            CustomPaint(size: Size(s, s), painter: _DiscPainter()),
            // Cover bulat + cincin emas
            Container(
              width: labelSize + 4,
              height: labelSize + 4,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFFC9A45C), width: 2),
              ),
              child: ClipOval(
                child: song.coverBytes != null
                    ? Image.memory(song.coverBytes!, fit: BoxFit.cover)
                    : GeneratedCover(title: song.title),
              ),
            ),
            // Lubang tengah
            Container(
              width: s * 0.09,
              height: s * 0.09,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: widget.holeColor,
                border: Border.all(color: const Color(0xFFC9A45C), width: 1),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DiscPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2;

    // Badan hitam
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = const RadialGradient(
          colors: [Color(0xFF1C1C1E), Color(0xFF070707)],
        ).createShader(Rect.fromCircle(center: c, radius: r)),
    );

    // Alur piringan (cincin tipis)
    final groove = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.6
      ..color = Colors.white.withOpacity(0.09);
    for (var g = r * 0.62; g < r * 0.95; g += r * 0.045) {
      canvas.drawCircle(c, g, groove);
    }

    // Kilap melintang (biar kelihatan muter)
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = SweepGradient(
          colors: [
            Colors.transparent,
            Colors.white.withOpacity(0.16),
            Colors.transparent,
            Colors.transparent,
            Colors.white.withOpacity(0.16),
            Colors.transparent,
          ],
          stops: const [0.0, 0.12, 0.25, 0.5, 0.62, 0.75],
          transform: const GradientRotation(pi / 5),
        ).createShader(Rect.fromCircle(center: c, radius: r)),
    );

    // Pinggiran piringan
    canvas.drawCircle(
      c,
      r - 0.75,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = const Color(0xFF3A3A3F),
    );
  }

  @override
  bool shouldRepaint(_DiscPainter old) => false;
}
