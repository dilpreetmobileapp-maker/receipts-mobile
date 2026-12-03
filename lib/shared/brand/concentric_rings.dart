import 'package:flutter/material.dart';

/// Decorative circle with soft halo bands, drawn on navy chrome.
///
/// Mirrors a CSS circle with `border: 1px` and stacked spread box-shadows:
/// each band in [bands] is `(spread, opacity)` painted outside the circle.
class ConcentricRings extends StatelessWidget {
  const ConcentricRings({
    super.key,
    required this.diameter,
    this.borderOpacity = 0.09,
    this.bands = const [(46, 0.025), (92, 0.02)],
  });

  final double diameter;
  final double borderOpacity;
  final List<(double, double)> bands;

  double get extent {
    var max = 0.0;
    for (final (spread, _) in bands) {
      if (spread > max) max = spread;
    }
    return diameter + max * 2;
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: CustomPaint(
        size: Size.square(extent),
        painter: _RingsPainter(
          radius: diameter / 2,
          borderOpacity: borderOpacity,
          bands: bands,
        ),
      ),
    );
  }
}

class _RingsPainter extends CustomPainter {
  const _RingsPainter({
    required this.radius,
    required this.borderOpacity,
    required this.bands,
  });

  final double radius;
  final double borderOpacity;
  final List<(double, double)> bands;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final inner = Rect.fromCircle(center: center, radius: radius);

    for (final (spread, opacity) in bands) {
      final band = Path()
        ..fillType = PathFillType.evenOdd
        ..addOval(Rect.fromCircle(center: center, radius: radius + spread))
        ..addOval(inner);
      canvas.drawPath(
        band,
        Paint()..color = Colors.white.withValues(alpha: opacity),
      );
    }

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = Colors.white.withValues(alpha: borderOpacity),
    );
  }

  @override
  bool shouldRepaint(_RingsPainter old) =>
      old.radius != radius ||
      old.borderOpacity != borderOpacity ||
      old.bands != bands;
}
