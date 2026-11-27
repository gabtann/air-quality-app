import 'package:flutter/material.dart';

/// Latar animasi: garis-garis lengkung halus yang bergeser perlahan ke kanan.
class WindBackground extends StatefulWidget {
  final Color color;

  const WindBackground({super.key, required this.color});

  @override
  State<WindBackground> createState() => _WindBackgroundState();
}

class _WindBackgroundState extends State<WindBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 12),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: RepaintBoundary(
        // Transisi warna halus saat warna AQI berganti
        child: TweenAnimationBuilder<Color?>(
          tween: ColorTween(end: widget.color),
          duration: const Duration(milliseconds: 600),
          builder: (context, color, _) => AnimatedBuilder(
            animation: _controller,
            builder: (context, _) => CustomPaint(
              size: Size.infinite,
              painter: _WindPainter(
                progress: _controller.value,
                color: color ?? widget.color,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _WindPainter extends CustomPainter {
  final double progress;
  final Color color;

  _WindPainter({required this.progress, required this.color});

  static const int _lineCount = 7;

  @override
  void paint(Canvas canvas, Size size) {
    for (var i = 0; i < _lineCount; i++) {
      // Posisi vertikal, panjang, dan kecepatan berbeda tiap garis
      final y = size.height * (0.10 + i * 0.125) + (i.isOdd ? 14 : -10);
      final length = size.width * (0.35 + 0.15 * (i % 3));
      final amplitude = 10.0 + (i % 3) * 6;
      // Kelipatan bulat supaya putaran ulang tetap mulus
      final speed = (i % 3 == 0) ? 2 : 1;
      final phase = (progress * speed + i * 0.17) % 1.0;
      final x = -length + phase * (size.width + length);

      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 1.5 + (i % 3) * 0.5
        ..color = color.withValues(alpha: 0.10 + (i % 3) * 0.04);

      final path = Path()
        ..moveTo(x, y)
        ..cubicTo(
          x + length * 0.3, y - amplitude,
          x + length * 0.65, y + amplitude,
          x + length, y,
        );
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(_WindPainter old) =>
      old.progress != progress || old.color != color;
}
