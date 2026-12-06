import 'dart:math';
import 'package:flutter/material.dart';
import '../models/album.dart';

/// Cover album/artis/grup: digambar dari NAMA artisnya (bukan dari lagu).
/// Gradien + cincin dekorasi + inisial besar, kayak foto profil.
/// Nama sama = tampilan sama.
class AlbumCover extends StatelessWidget {
  final Album album;

  const AlbumCover({super.key, required this.album});

  int _seed() {
    var h = 7;
    for (final c in album.name.trim().toLowerCase().codeUnits) {
      h = (h * 37 + c) & 0x7fffffff;
    }
    return h;
  }

  // "Alan Walker" -> AW, "Bleachers" -> B
  String _initials() {
    final words = album.name
        .trim()
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();
    if (words.isEmpty) return '?';
    if (words.length == 1) return words.first[0].toUpperCase();
    return (words[0][0] + words[1][0]).toUpperCase();
  }

  Widget _ring(double size, double opacity) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: Colors.white.withOpacity(opacity),
          width: size * 0.12,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final rnd = Random(_seed());
    final hue = rnd.nextDouble() * 360;
    final c1 = HSLColor.fromAHSL(1, hue, 0.70, 0.55).toColor();
    final c2 = HSLColor.fromAHSL(1, (hue + 50) % 360, 0.75, 0.30).toColor();

    return LayoutBuilder(
      builder: (context, box) {
        final s = box.maxWidth;
        return Stack(
          fit: StackFit.expand,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [c1, c2],
                ),
              ),
            ),
            Positioned(right: -s * 0.25, top: -s * 0.25, child: _ring(s * 0.8, 0.12)),
            Positioned(left: -s * 0.3, bottom: -s * 0.3, child: _ring(s * 0.9, 0.10)),
            Center(
              child: Container(
                width: s * 0.56,
                height: s * 0.56,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withOpacity(0.18),
                  border: Border.all(
                    color: Colors.white.withOpacity(0.55),
                    width: max(1.5, s * 0.012),
                  ),
                ),
                child: Text(
                  _initials(),
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontWeight: FontWeight.w700,
                    fontSize: s * 0.24,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
