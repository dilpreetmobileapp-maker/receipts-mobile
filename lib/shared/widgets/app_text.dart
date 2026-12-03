import 'package:flutter/material.dart';

import '../../core/typography/app_typography.dart';

enum AppTextVariant {
  display,
  heading,
  title,
  body,
  bodySecondary,
  caption,
  label,
  button,
  link,
  eyebrow,
}

/// Typography-aware text widget backed by the design system.
class AppText extends StatelessWidget {
  const AppText(
    this.text, {
    super.key,
    this.variant = AppTextVariant.body,
    this.color,
    this.textAlign,
    this.maxLines,
    this.overflow,
    this.fontWeight,
    this.fontSize,
    this.height,
    this.decoration,
    this.fontStyle,
    this.letterSpacing,
  });

  final String text;
  final AppTextVariant variant;
  final Color? color;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow? overflow;
  final FontWeight? fontWeight;
  final double? fontSize;
  final double? height;
  final TextDecoration? decoration;
  final FontStyle? fontStyle;
  final double? letterSpacing;

  @override
  Widget build(BuildContext context) {
    final base = _styleFor(context);
    return Text(
      variant == AppTextVariant.eyebrow ? text.toUpperCase() : text,
      textAlign: textAlign,
      maxLines: maxLines,
      overflow: overflow,
      style: base.copyWith(
        color: color ?? base.color,
        fontWeight: fontWeight ?? base.fontWeight,
        fontSize: fontSize ?? base.fontSize,
        height: height ?? base.height,
        decoration: decoration,
        fontStyle: fontStyle,
        letterSpacing: letterSpacing ?? base.letterSpacing,
      ),
    );
  }

  TextStyle _styleFor(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    return switch (variant) {
      AppTextVariant.display => theme.displaySmall ?? AppTypography.textTheme.displaySmall!,
      AppTextVariant.heading => theme.headlineMedium ?? AppTypography.textTheme.headlineMedium!,
      AppTextVariant.title => theme.titleLarge ?? AppTypography.textTheme.titleLarge!,
      AppTextVariant.body => theme.bodyLarge ?? AppTypography.textTheme.bodyLarge!,
      AppTextVariant.bodySecondary => theme.bodyMedium ?? AppTypography.textTheme.bodyMedium!,
      AppTextVariant.caption => AppTypography.caption,
      AppTextVariant.label => AppTypography.inputLabel,
      AppTextVariant.button => AppTypography.button,
      AppTextVariant.link => AppTypography.link,
      AppTextVariant.eyebrow => AppTypography.eyebrow,
    };
  }
}
