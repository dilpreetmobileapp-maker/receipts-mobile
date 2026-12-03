import 'package:flutter/material.dart';

import '../../../../core/colors/app_colors.dart';
import '../../../../shared/widgets/app_text.dart';

/// Shared auth footer: Back to home · View pricing
class AuthFooter extends StatelessWidget {
  const AuthFooter({
    super.key,
    this.onBackToHome,
    this.onViewPricing,
  });

  final VoidCallback? onBackToHome;
  final VoidCallback? onViewPricing;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 2,
      children: [
        _FooterLink(
          label: 'Back to home',
          onPressed: onBackToHome,
          color: AppColors.textSecondary,
          fontWeight: FontWeight.w500,
        ),
        const AppText(
          '·',
          variant: AppTextVariant.bodySecondary,
          color: AppColors.textTertiary,
        ),
        _FooterLink(
          label: 'View pricing',
          onPressed: onViewPricing,
          color: AppColors.textLink,
          fontWeight: FontWeight.w600,
        ),
      ],
    );
  }
}

class _FooterLink extends StatelessWidget {
  const _FooterLink({
    required this.label,
    required this.onPressed,
    required this.color,
    required this.fontWeight,
  });

  final String label;
  final VoidCallback? onPressed;
  final Color color;
  final FontWeight fontWeight;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        foregroundColor: color,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
        minimumSize: const Size(0, 44),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      child: AppText(
        label,
        variant: AppTextVariant.bodySecondary,
        color: color,
        fontWeight: fontWeight,
      ),
    );
  }
}
