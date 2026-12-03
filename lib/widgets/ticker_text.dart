import 'package:flutter/material.dart';

/// Teks satu baris. Kalau muat, diam. Kalau kepanjangan, geser terus ke kiri
/// mulus tanpa putus (kayak teks berjalan di tempat umum), lalu muncul lagi
/// dari kanan.
class TickerText extends StatefulWidget {
  final String text;
  final TextStyle? style;
  final double pixelsPerSecond; // kecepatan geser
  final double gap; // jarak antara akhir teks dan awal teks yang muncul lagi

  const TickerText({
    super.key,
    required this.text,
    this.style,
    this.pixelsPerSecond = 32,
    this.gap = 48,
  });

  @override
  State<TickerText> createState() => _TickerTextState();
}

class _TickerTextState extends State<TickerText>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _run(double cycle) {
    final ms = (cycle / widget.pixelsPerSecond * 1000).round();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final d = Duration(milliseconds: ms);
      if (_c.duration != d || !_c.isAnimating) {
        _c.duration = d;
        _c.repeat();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final style = DefaultTextStyle.of(context).style.merge(widget.style);

    return LayoutBuilder(
      builder: (context, box) {
        final tp = TextPainter(
          text: TextSpan(text: widget.text, style: style),
          textDirection: TextDirection.ltr,
          maxLines: 1,
        )..layout();

        // Muat -> diam
        if (tp.width <= box.maxWidth) {
          _c.stop();
          return Text(widget.text, style: style, maxLines: 1);
        }

        final cycle = tp.width + widget.gap;
        _run(cycle);

        return ClipRect(
          child: SizedBox(
            height: tp.height,
            width: double.infinity,
            child: AnimatedBuilder(
              animation: _c,
              builder: (_, __) => OverflowBox(
                alignment: Alignment.centerLeft,
                minWidth: 0,
                maxWidth: double.infinity,
                child: Transform.translate(
                  offset: Offset(-_c.value * cycle, 0),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(widget.text, style: style, maxLines: 1),
                      SizedBox(width: widget.gap),
                      Text(widget.text, style: style, maxLines: 1),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
