import 'package:flutter/material.dart';

import '../../core/colors/app_colors.dart';
import '../../core/dimensions/app_spacing.dart';
import '../buttons/primary_button.dart';
import '../spacing/gaps.dart';
import 'app_text.dart';

class AppErrorWidget extends StatelessWidget {
  const AppErrorWidget({
    super.key,
    required this.message,
    this.title = 'Something went wrong',
    this.onRetry,
    this.retryLabel = 'Try again',
    this.icon = Icons.error_outline_rounded,
  });

  final String message;
  final String title;
  final VoidCallback? onRetry;
  final String retryLabel;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: AppColors.error),
            const VGap.md(),
            AppText(title, variant: AppTextVariant.title, textAlign: TextAlign.center),
            const VGap.xs(),
            AppText(
              message,
              variant: AppTextVariant.bodySecondary,
              textAlign: TextAlign.center,
            ),
            if (onRetry != null) ...[
              const VGap.lg(),
              PrimaryButton(
                label: retryLabel,
                onPressed: onRetry,
                width: 180,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
