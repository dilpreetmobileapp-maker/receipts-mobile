import 'package:flutter/material.dart';

import '../../core/colors/app_colors.dart';
import '../../core/dimensions/app_radius.dart';
import '../../core/dimensions/app_spacing.dart';
import '../buttons/primary_button.dart';
import '../buttons/secondary_button.dart';
import '../spacing/gaps.dart';
import '../widgets/app_text.dart';

Future<T?> showAppDialog<T>({
  required BuildContext context,
  required String title,
  String? message,
  String? primaryLabel,
  String? secondaryLabel,
  VoidCallback? onPrimary,
  VoidCallback? onSecondary,
  bool barrierDismissible = true,
}) {
  return showDialog<T>(
    context: context,
    barrierDismissible: barrierDismissible,
    builder: (context) {
      return Dialog(
        backgroundColor: AppColors.surface,
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.dialog),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppText(title, variant: AppTextVariant.title),
              if (message != null) ...[
                const VGap.sm(),
                AppText(message, variant: AppTextVariant.bodySecondary),
              ],
              const VGap.lg(),
              if (primaryLabel != null)
                PrimaryButton(
                  label: primaryLabel,
                  onPressed: () {
                    Navigator.of(context).pop(true);
                    onPrimary?.call();
                  },
                ),
              if (secondaryLabel != null) ...[
                const VGap.sm(),
                SecondaryButton(
                  label: secondaryLabel,
                  expanded: true,
                  borderColor: AppColors.border,
                  onPressed: () {
                    Navigator.of(context).pop(false);
                    onSecondary?.call();
                  },
                ),
              ],
            ],
          ),
        ),
      );
    },
  );
}
