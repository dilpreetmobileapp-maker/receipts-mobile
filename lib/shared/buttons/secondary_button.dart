import 'package:flutter/material.dart';

import '../../core/colors/app_colors.dart';
import '../../core/dimensions/app_radius.dart';
import '../../core/dimensions/app_sizes.dart';
import '../../core/dimensions/app_spacing.dart';
import '../loaders/loading_indicator.dart';
import '../widgets/app_text.dart';

class SecondaryButton extends StatelessWidget {
  const SecondaryButton({
    super.key,
    required this.label,
    this.onPressed,
    this.isLoading = false,
    this.isEnabled = true,
    this.width,
    this.height = AppSizes.buttonHeight,
    this.borderRadius = AppRadius.socialButton,
    this.icon,
    this.leading,
    this.borderColor,
    this.backgroundColor,
    this.foregroundColor,
    this.expanded = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;
  final bool isEnabled;
  final double? width;
  final double height;
  final BorderRadius borderRadius;
  final IconData? icon;
  final Widget? leading;
  final Color? borderColor;
  final Color? backgroundColor;
  final Color? foregroundColor;
  final bool expanded;

  bool get _canTap => isEnabled && !isLoading && onPressed != null;

  @override
  Widget build(BuildContext context) {
    final border = borderColor ?? AppColors.borderStrong;
    final bg = backgroundColor ?? AppColors.surface;
    final fg = foregroundColor ?? AppColors.textPrimary;

    return SizedBox(
      width: width ?? (expanded ? double.infinity : null),
      height: height,
      child: OutlinedButton(
        onPressed: _canTap ? onPressed : null,
        style: OutlinedButton.styleFrom(
          backgroundColor: bg,
          foregroundColor: fg,
          disabledForegroundColor: AppColors.disabledText,
          minimumSize: Size(0, height),
          side: BorderSide(color: _canTap ? border : AppColors.disabled),
          shape: RoundedRectangleBorder(borderRadius: borderRadius),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
        ),
        child: isLoading
            ? LoadingIndicator(size: 20, color: fg, strokeWidth: 2.2)
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (leading != null) ...[
                    leading!,
                    const SizedBox(width: AppSpacing.xs),
                  ] else if (icon != null) ...[
                    Icon(icon, size: AppSizes.buttonIconSize, color: fg),
                    const SizedBox(width: AppSpacing.xs),
                  ],
                  Flexible(
                    child: AppText(
                      label,
                      variant: AppTextVariant.button,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: _canTap ? fg : AppColors.disabledText,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
