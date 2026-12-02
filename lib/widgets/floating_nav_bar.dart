import 'package:flutter/material.dart';

// Navigasi bawah melayang: kiri (lagu), tengah (+), kanan (list grup).
// Bentuk bar punya lekukan di tengah tempat tombol + berada.
class FloatingNavBar extends StatelessWidget {
  final int selectedIndex; // 0 = lagu (favorit), 1 = list grup
  final ValueChanged<int> onTab;
  final VoidCallback onAdd;

  const FloatingNavBar({
    super.key,
    required this.selectedIndex,
    required this.onTab,
    required this.onAdd,
  });

  static const _purple = Color(0xFF7C5CFF);
  static const _barHeight = 64.0;
  static const _bump = 14.0;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final barColor = dark ? const Color(0xFF232227) : Colors.white;
    final idle = dark ? Colors.white38 : Colors.black54;
    final active = dark ? Colors.white : Colors.black87;

    return SizedBox(
      height: _barHeight + _bump,
      child: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(painter: _BarPainter(barColor)),
          ),
          // Dua menu samping, bagian tengah dikosongkan buat tombol +
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: _barHeight,
            child: Row(
              children: [
                Expanded(
                    child: _item(Icons.music_note_rounded, 0, active, idle)),
                const SizedBox(width: 96),
                Expanded(child: _item(Icons.menu_rounded, 1, active, idle)),
              ],
            ),
          ),
          Positioned(
            top: 6,
            left: 0,
            right: 0,
            child: Center(child: _addButton(dark, barColor)),
          ),
        ],
      ),
    );
  }

  Widget _item(IconData icon, int index, Color active, Color idle) {
    final on = selectedIndex == index;
    return InkResponse(
      onTap: () => onTab(index),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 28, color: on ? active : idle),
          const SizedBox(height: 4),
          // Titik kecil penanda menu yang aktif
          Container(
            width: 5,
            height: 5,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: on ? _purple : Colors.transparent,
            ),
          ),
        ],
      ),
    );
  }

  Widget _addButton(bool dark, Color barColor) {
    return GestureDetector(
      onTap: onAdd,
      child: Container(
        width: 56,
        height: 56,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: dark ? barColor : _purple,
          border: dark ? Border.all(color: _purple, width: 2.5) : null,
          boxShadow: [
            BoxShadow(
              color: _purple.withOpacity(0.55),
              blurRadius: 20,
              spreadRadius: 1,
            ),
          ],
        ),
        child: const Icon(Icons.add, size: 30, color: Colors.white),
      ),
    );
  }
}

// Menggambar bar dengan lekukan di tengah atas
class _BarPainter extends CustomPainter {
  final Color color;
  const _BarPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    const bump = 14.0; // tinggi lekukan
    const r = 28.0; // lengkung sudut bar
    const half = 70.0; // setengah lebar lekukan
    final cx = size.width / 2;
    const top = bump;

    final path = Path()
      ..moveTo(r, top)
      ..lineTo(cx - half, top)
      ..cubicTo(cx - 36, top, cx - 26, 0, cx, 0)
      ..cubicTo(cx + 26, 0, cx + 36, top, cx + half, top)
      ..lineTo(size.width - r, top)
      ..arcToPoint(Offset(size.width, top + r),
          radius: const Radius.circular(r))
      ..lineTo(size.width, size.height - r)
      ..arcToPoint(Offset(size.width - r, size.height),
          radius: const Radius.circular(r))
      ..lineTo(r, size.height)
      ..arcToPoint(Offset(0, size.height - r),
          radius: const Radius.circular(r))
      ..lineTo(0, top + r)
      ..arcToPoint(const Offset(r, top), radius: const Radius.circular(r))
      ..close();

    canvas.drawShadow(path, Colors.black.withOpacity(0.35), 6, false);
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_BarPainter old) => old.color != color;
}
