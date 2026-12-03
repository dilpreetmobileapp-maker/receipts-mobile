import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Multi-colour Google "G".
class GoogleLogo extends StatelessWidget {
  const GoogleLogo({super.key, this.size = 18});

  final double size;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(size: Size.square(size), painter: _GooglePainter());
  }
}

class _GooglePainter extends CustomPainter {
  static const _blue = Color(0xFF4285F4);
  static const _green = Color(0xFF34A853);
  static const _yellow = Color(0xFFFBBC05);
  static const _red = Color(0xFFEA4335);

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.width * 0.2;
    final rect = Rect.fromLTWH(
      stroke / 2,
      stroke / 2,
      size.width - stroke,
      size.height - stroke,
    );
    double rad(double deg) => deg * math.pi / 180;

    void arc(Color color, double from, double to) {
      canvas.drawArc(
        rect,
        rad(from),
        rad(to - from),
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..color = color,
      );
    }

    arc(_blue, -2, 45);
    arc(_green, 45, 160);
    arc(_yellow, 160, 212);
    arc(_red, 212, 318);

    final mid = size.height / 2;
    canvas.drawRect(
      Rect.fromLTRB(size.width / 2, mid - stroke / 2, size.width, mid + stroke / 2),
      Paint()..color = _blue,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Four-square Microsoft logo.
class MicrosoftLogo extends StatelessWidget {
  const MicrosoftLogo({super.key, this.size = 16});

  final double size;

  @override
  Widget build(BuildContext context) {
    final tile = size * 0.44;
    final gap = size - tile * 2;
    Widget square(Color c) => Container(width: tile, height: tile, color: c);

    return SizedBox.square(
      dimension: size,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              square(const Color(0xFFF25022)),
              SizedBox(width: gap),
              square(const Color(0xFF7FBA00)),
            ],
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              square(const Color(0xFF00A4EF)),
              SizedBox(width: gap),
              square(const Color(0xFFFFB900)),
            ],
          ),
        ],
      ),
    );
  }
}
