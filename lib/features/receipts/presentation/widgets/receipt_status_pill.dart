import 'package:flutter/material.dart';

import '../../../../core/colors/app_colors.dart';
import '../../../../core/dimensions/app_radius.dart';
import '../../../../core/dimensions/app_spacing.dart';
import '../../../../shared/widgets/app_text.dart';
import '../../domain/receipt_display_status.dart';

extension StatusToneColor on StatusTone {
  Color get color => switch (this) {
        StatusTone.ok => AppColors.success,
        StatusTone.info => AppColors.launch,
        StatusTone.warn => AppColors.warning,
        StatusTone.bad => AppColors.error,
      };
}

class ReceiptStatusPill extends StatelessWidget {
  const ReceiptStatusPill({super.key, required this.status});

  final ReceiptDisplayStatus status;

  @override
  Widget build(BuildContext context) {
    final color = status.tone.color;
    final pill = Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xs,
        vertical: AppSpacing.xxs,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: AppText(
        status.label,
        variant: AppTextVariant.caption,
        color: color,
        fontWeight: FontWeight.w700,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
    final detail = status.detail;
    return detail == null || detail.isEmpty
        ? pill
        : Tooltip(message: detail, child: pill);
  }
}
