import 'package:flutter/material.dart';

import '../models/air_quality.dart';

/// Bar skala AQI 0-500 dengan penanda posisi nilai saat ini.
class AqiScaleBar extends StatelessWidget {
  final int? aqi;

  const AqiScaleBar({super.key, required this.aqi});

  static const double _max = 500;
  static const double _barHeight = 10;

  static const List<int> _ticks = [0, 50, 100, 150, 200, 300, 500];

  @override
  Widget build(BuildContext context) {
    final value = aqi;
    final fraction = value == null ? null : value.clamp(0, 500) / _max;
    final labelStyle = Theme.of(context)
        .textTheme
        .labelSmall
        ?.copyWith(fontSize: 10, color: Theme.of(context).colorScheme.outline);

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        const labelWidth = 28.0;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: 8,
              child: CustomPaint(
                painter: _MarkerPainter(
                  fraction: fraction,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
            ),
            const SizedBox(height: 2),
            ClipRRect(
              borderRadius: BorderRadius.circular(_barHeight / 2),
              child: SizedBox(
                height: _barHeight,
                // stretch: ColoredBox tanpa child butuh tinggi dari constraint,
                // kalau tidak segmen berukuran 0 dan tidak tergambar
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = 0; i < AirQuality.levels.length; i++)
                      Expanded(
                        // lebar segmen = rentang nilainya
                        flex: AirQuality.levels[i].max -
                            (i == 0 ? 0 : AirQuality.levels[i - 1].max),
                        child: ColoredBox(
                          color: Color(AirQuality.levels[i].color),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 4),
            SizedBox(
              height: 14,
              child: Stack(
                children: [
                  for (final t in _ticks)
                    Positioned(
                      left: (t / _max * width - labelWidth / 2)
                          .clamp(0.0, width - labelWidth),
                      width: labelWidth,
                      child: Text(
                        '$t',
                        textAlign: TextAlign.center,
                        style: labelStyle,
                      ),
                    ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Segitiga kecil menghadap ke bawah di posisi nilai AQI.
class _MarkerPainter extends CustomPainter {
  final double? fraction;
  final Color color;

  _MarkerPainter({required this.fraction, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final f = fraction;
    if (f == null) return;
    const half = 5.0;
    final x = (f * size.width).clamp(half, size.width - half);
    final path = Path()
      ..moveTo(x - half, 0)
      ..lineTo(x + half, 0)
      ..lineTo(x, size.height)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_MarkerPainter old) =>
      old.fraction != fraction || old.color != color;
}
