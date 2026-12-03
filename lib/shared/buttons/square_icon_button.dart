import 'package:flutter/material.dart';

import '../../core/colors/app_colors.dart';
import '../../core/dimensions/app_radius.dart';
import '../loaders/loading_indicator.dart';

/// 44px white rounded-square icon button (back, sign out, refresh).
class SquareIconButton extends StatelessWidget {
  const SquareIconButton({
    super.key,
    required this.icon,
    required this.semanticLabel,
    this.onPressed,
    this.isLoading = false,
    this.size = 44,
    this.iconColor = AppColors.textSecondary,
    this.tooltip,
  });

  final IconData icon;
  final String semanticLabel;
  final VoidCallback? onPressed;
  final bool isLoading;
  final double size;
  final Color iconColor;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final button = Semantics(
      button: true,
      label: semanticLabel,
      excludeSemantics: true,
      child: Material(
        color: AppColors.surface,
        shape: const RoundedRectangleBorder(
          borderRadius: AppRadius.iconButton,
          side: BorderSide(color: AppColors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: isLoading ? null : onPressed,
          child: SizedBox.square(
            dimension: size,
            child: Center(
              child: isLoading
                  ? LoadingIndicator(size: 18, color: iconColor, strokeWidth: 2)
                  : Icon(icon, size: 20, color: iconColor),
            ),
          ),
        ),
      ),
    );
    if (tooltip == null) return button;
    return Tooltip(message: tooltip!, child: button);
  }
}
