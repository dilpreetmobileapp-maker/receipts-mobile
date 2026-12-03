import 'package:flutter/material.dart';

import '../../core/dimensions/app_spacing.dart';

/// Vertical gap using design-system spacing tokens.
class VGap extends StatelessWidget {
  const VGap(this.size, {super.key});

  const VGap.xxs({super.key}) : size = AppSpacing.xxs;
  const VGap.xs({super.key}) : size = AppSpacing.xs;
  const VGap.sm({super.key}) : size = AppSpacing.sm;
  const VGap.md({super.key}) : size = AppSpacing.md;
  const VGap.lg({super.key}) : size = AppSpacing.lg;
  const VGap.xl({super.key}) : size = AppSpacing.xl;
  const VGap.xxl({super.key}) : size = AppSpacing.xxl;

  final double size;

  @override
  Widget build(BuildContext context) => SizedBox(height: size);
}

/// Horizontal gap using design-system spacing tokens.
class HGap extends StatelessWidget {
  const HGap(this.size, {super.key});

  const HGap.xxs({super.key}) : size = AppSpacing.xxs;
  const HGap.xs({super.key}) : size = AppSpacing.xs;
  const HGap.sm({super.key}) : size = AppSpacing.sm;
  const HGap.md({super.key}) : size = AppSpacing.md;
  const HGap.lg({super.key}) : size = AppSpacing.lg;
  const HGap.xl({super.key}) : size = AppSpacing.xl;

  final double size;

  @override
  Widget build(BuildContext context) => SizedBox(width: size);
}

/// Symmetric padding helper using design-system spacing.
class AppPadding extends StatelessWidget {
  const AppPadding({
    super.key,
    required this.child,
    this.all,
    this.horizontal,
    this.vertical,
    this.left,
    this.top,
    this.right,
    this.bottom,
  });

  const AppPadding.screen({super.key, required this.child})
      : all = null,
        horizontal = AppSpacing.lg,
        vertical = AppSpacing.md,
        left = null,
        top = null,
        right = null,
        bottom = null;

  final Widget child;
  final double? all;
  final double? horizontal;
  final double? vertical;
  final double? left;
  final double? top;
  final double? right;
  final double? bottom;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: left ?? horizontal ?? all ?? 0,
        right: right ?? horizontal ?? all ?? 0,
        top: top ?? vertical ?? all ?? 0,
        bottom: bottom ?? vertical ?? all ?? 0,
      ),
      child: child,
    );
  }
}
