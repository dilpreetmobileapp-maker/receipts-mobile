import 'package:flutter/material.dart';

import '../../../../core/colors/app_colors.dart';
import '../../../../core/dimensions/app_radius.dart';
import '../../../../core/dimensions/app_sizes.dart';
import '../../../../core/dimensions/app_spacing.dart';
import '../../../../shared/spacing/gaps.dart';
import '../../../../shared/widgets/app_text.dart';

enum NoticeTone { warning, error, info }

class UploadNoticeBanner extends StatelessWidget {
  const UploadNoticeBanner({
    super.key,
    required this.title,
    required this.message,
    this.tone = NoticeTone.warning,
    this.actionLabel,
    this.onAction,
    this.icon,
  });

  final String title;
  final String message;
  final NoticeTone tone;
  final String? actionLabel;
  final VoidCallback? onAction;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final (Color accent, Color surface, IconData toneIcon) = switch (tone) {
      NoticeTone.warning => (
          AppColors.warning,
          AppColors.warningSurface,
          Icons.workspace_premium_rounded,
        ),
      NoticeTone.error => (
          AppColors.error,
          AppColors.errorSurface,
          Icons.error_outline_rounded,
        ),
      NoticeTone.info => (
          AppColors.accent,
          AppColors.accentSoft,
          Icons.info_outline_rounded,
        ),
    };

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: AppRadius.card,
        border: Border.all(color: accent.withValues(alpha: 0.25)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon ?? toneIcon, color: accent, size: AppSizes.iconLg),
          const HGap.sm(),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText(
                  title,
                  variant: AppTextVariant.label,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
                const VGap.xxs(),
                AppText(
                  message,
                  variant: AppTextVariant.caption,
                  color: AppColors.textSecondary,
                  height: 1.45,
                ),
                if (actionLabel != null && onAction != null) ...[
                  const VGap.sm(),
                  TextButton(
                    onPressed: onAction,
                    style: TextButton.styleFrom(
                      foregroundColor: accent,
                      padding: EdgeInsets.zero,
                      minimumSize: const Size(0, AppSizes.buttonHeightCompact),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: AppText(
                      actionLabel!,
                      variant: AppTextVariant.label,
                      color: accent,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
