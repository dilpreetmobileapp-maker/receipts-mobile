import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';

/// Outline border that also paints a soft halo outside the field when
/// focused, matching the web inputs' `box-shadow: 0 0 0 3px` focus ring.
class FocusRingBorder extends OutlineInputBorder {
  const FocusRingBorder({
    super.borderSide,
    super.borderRadius,
    this.ringColor = Colors.transparent,
    this.ringWidth = 3,
  });

  final Color ringColor;
  final double ringWidth;

  @override
  FocusRingBorder copyWith({
    BorderSide? borderSide,
    BorderRadius? borderRadius,
    double? gapPadding,
    Color? ringColor,
    double? ringWidth,
  }) {
    return FocusRingBorder(
      borderSide: borderSide ?? this.borderSide,
      borderRadius: borderRadius ?? this.borderRadius,
      ringColor: ringColor ?? this.ringColor,
      ringWidth: ringWidth ?? this.ringWidth,
    );
  }

  @override
  ShapeBorder? lerpFrom(ShapeBorder? a, double t) {
    if (a is OutlineInputBorder) {
      final from = a is FocusRingBorder ? a : _plain(a);
      return _lerp(from, this, t);
    }
    return super.lerpFrom(a, t);
  }

  @override
  ShapeBorder? lerpTo(ShapeBorder? b, double t) {
    if (b is OutlineInputBorder) {
      final to = b is FocusRingBorder ? b : _plain(b);
      return _lerp(this, to, t);
    }
    return super.lerpTo(b, t);
  }

  static FocusRingBorder _plain(OutlineInputBorder b) => FocusRingBorder(
        borderSide: b.borderSide,
        borderRadius: b.borderRadius,
        ringColor: Colors.transparent,
      );

  static FocusRingBorder _lerp(FocusRingBorder a, FocusRingBorder b, double t) {
    return FocusRingBorder(
      borderSide: BorderSide.lerp(a.borderSide, b.borderSide, t),
      borderRadius: BorderRadius.lerp(a.borderRadius, b.borderRadius, t)!,
      ringColor: Color.lerp(a.ringColor, b.ringColor, t)!,
      ringWidth: lerpDouble(a.ringWidth, b.ringWidth, t)!,
    );
  }

  @override
  void paint(
    Canvas canvas,
    Rect rect, {
    double? gapStart,
    double gapExtent = 0.0,
    double gapPercentage = 0.0,
    TextDirection? textDirection,
  }) {
    if (ringColor.a > 0 && ringWidth > 0) {
      final ring = borderRadius
          .toRRect(rect)
          .inflate(ringWidth / 2 + borderSide.width / 2);
      canvas.drawRRect(
        ring,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = ringWidth
          ..color = ringColor,
      );
    }
    super.paint(
      canvas,
      rect,
      gapStart: gapStart,
      gapExtent: gapExtent,
      gapPercentage: gapPercentage,
      textDirection: textDirection,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is FocusRingBorder &&
      super == other &&
      other.ringColor == ringColor &&
      other.ringWidth == ringWidth;

  @override
  int get hashCode => Object.hash(super.hashCode, ringColor, ringWidth);
}
