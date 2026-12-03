import 'package:flutter/material.dart';

import '../../core/colors/app_colors.dart';

/// Rounded tile holding the FinanceBee mark. Size is the outer tile;
/// the mark stays centered with even padding at every breakpoint.
class BrandMark extends StatelessWidget {
  const BrandMark({
    super.key,
    this.size = 36,
    this.radius,
    this.elevated = false,
    this.bordered = false,
  });

  final double size;
  final double? radius;

  /// Heavy drop shadow + soft halo used on the splash.
  final bool elevated;

  /// Thin rule border for marks placed on white surfaces.
  final bool bordered;

  @override
  Widget build(BuildContext context) {
    final r = radius ?? size * 0.28;
    final inner = size * 0.72;

    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(r),
        border: bordered ? Border.all(color: AppColors.border) : null,
        boxShadow: elevated
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.35),
                  blurRadius: 44,
                  offset: const Offset(0, 18),
                ),
                BoxShadow(
                  color: Colors.white.withValues(alpha: 0.06),
                  spreadRadius: 6,
                ),
              ]
            : [
                BoxShadow(
                  color: AppColors.navyDeep.withValues(alpha: 0.08),
                  spreadRadius: 1,
                ),
              ],
      ),
      child: BrandLogo(size: inner),
    );
  }
}

/// Hexagon mark only. Used inside [BrandMark] and in compact logo wells.
class BrandLogo extends StatelessWidget {
  const BrandLogo({super.key, required this.size});

  final double size;

  static const String asset = 'assets/brand/logo_mark.png';

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      asset,
      width: size,
      height: size,
      fit: BoxFit.contain,
      alignment: Alignment.center,
      filterQuality: FilterQuality.high,
      semanticLabel: 'FinanceBee',
    );
  }
}

/// Full logo: mark, wordmark and tagline. Width tracks the screen and
/// stays inside a readable range so the lockup does not stretch.
class BrandLockup extends StatelessWidget {
  const BrandLockup({
    super.key,
    this.maxWidth,
    this.onDark = false,
    this.alignment = Alignment.centerLeft,
  });

  /// Width of the artwork. Height follows the logo's own proportions.
  final double? maxWidth;

  /// White wordmark for navy screens. No plate is drawn behind it.
  final bool onDark;

  final AlignmentGeometry alignment;

  static const String asset = 'assets/brand/logo_lockup.png';
  static const String assetOnDark = 'assets/brand/logo_lockup_on_dark.png';
  static const double aspectRatio = 809 / 272;

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.sizeOf(context).width;
    final width = maxWidth ?? (screen * 0.78).clamp(220.0, 440.0);

    return Semantics(
      label: 'FinanceBee. Smarter Finances Without the Sting',
      image: true,
      child: Image.asset(
        onDark ? assetOnDark : asset,
        width: width,
        height: width / aspectRatio,
        fit: BoxFit.contain,
        alignment: alignment,
        filterQuality: FilterQuality.high,
        excludeFromSemantics: true,
      ),
    );
  }
}
