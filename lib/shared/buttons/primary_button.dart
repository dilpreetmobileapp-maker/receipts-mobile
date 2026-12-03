import 'package:flutter/material.dart';

import '../../core/colors/app_colors.dart';
import '../../core/dimensions/app_radius.dart';
import '../../core/dimensions/app_sizes.dart';
import '../../core/dimensions/app_spacing.dart';
import '../loaders/loading_indicator.dart';
import '../widgets/app_text.dart';

class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    this.onPressed,
    this.isLoading = false,
    this.isEnabled = true,
    this.width,
    this.height = AppSizes.buttonHeight,
    this.borderRadius = AppRadius.button,
    this.icon,
    this.trailingIcon,
    this.backgroundColor,
    this.foregroundColor,
    this.elevation = 0,
    this.showShadow = true,
  });

  /// Blue in-app action (e.g. "Connect Xero").
  const PrimaryButton.accent({
    super.key,
    required this.label,
    this.onPressed,
    this.isLoading = false,
    this.isEnabled = true,
    this.width,
    this.height = AppSizes.buttonHeightCompact,
    this.borderRadius = AppRadius.buttonCompact,
    this.icon,
    this.trailingIcon,
    this.elevation = 0,
    this.showShadow = true,
  })  : backgroundColor = AppColors.accent,
        foregroundColor = Colors.white;

  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;
  final bool isEnabled;
  final double? width;
  final double height;
  final BorderRadius borderRadius;
  final IconData? icon;
  final IconData? trailingIcon;
  final Color? backgroundColor;
  final Color? foregroundColor;
  final double elevation;
  final bool showShadow;

  bool get _canTap => isEnabled && !isLoading && onPressed != null;

  @override
  Widget build(BuildContext context) {
    final bg = backgroundColor ?? AppColors.primary;
    final fg = foregroundColor ?? AppColors.textOnPrimary;
    final textColor = _canTap || isLoading ? fg : AppColors.disabledText;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      width: width ?? double.infinity,
      height: height,
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        boxShadow: showShadow && _canTap
            ? [
                BoxShadow(
                  color: bg.withValues(alpha: 0.28),
                  blurRadius: 16,
                  spreadRadius: -4,
                  offset: const Offset(0, 8),
                ),
              ]
            : null,
      ),
      child: ElevatedButton(
        onPressed: _canTap ? onPressed : null,
        style: ElevatedButton.styleFrom(
          elevation: elevation,
          minimumSize: Size(0, height),
          backgroundColor: bg,
          foregroundColor: fg,
          disabledBackgroundColor:
              isLoading ? bg.withValues(alpha: 0.85) : AppColors.disabled,
          disabledForegroundColor: textColor,
          shadowColor: Colors.transparent,
          shape: RoundedRectangleBorder(borderRadius: borderRadius),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
        ),
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          child: isLoading
              ? LoadingIndicator(
                  key: const ValueKey('loading'),
                  size: 22,
                  color: fg,
                  strokeWidth: 2.5,
                )
              : Row(
                  key: const ValueKey('label'),
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (icon != null) ...[
                      Icon(icon, size: AppSizes.buttonIconSize, color: textColor),
                      const SizedBox(width: AppSpacing.xs),
                    ],
                    Flexible(
                      child: AppText(
                        label,
                        variant: AppTextVariant.button,
                        color: textColor,
                        fontSize: height < AppSizes.buttonHeight ? 15 : null,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (trailingIcon != null) ...[
                      const SizedBox(width: AppSpacing.xs),
                      Icon(trailingIcon, size: 18, color: textColor),
                    ],
                  ],
                ),
        ),
      ),
    );
  }
}
