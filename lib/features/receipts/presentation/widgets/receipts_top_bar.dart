import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/colors/app_colors.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../shared/brand/brand_mark.dart';
import '../../../../shared/buttons/square_icon_button.dart';
import '../../../../shared/widgets/app_text.dart';

/// Back button + "Receipts" breadcrumb used across the Receipts module.
class ReceiptsTopBar extends StatelessWidget {
  const ReceiptsTopBar({
    super.key,
    this.fallbackRoute = AppRoutes.home,
    this.trailing,
  });

  /// Where to go when there is nothing to pop.
  final String fallbackRoute;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final logoWidth = Responsive.value<double>(
      context,
      phone: 118,
      tablet: 148,
    );

    return Row(
      children: [
        SquareIconButton(
          icon: Icons.arrow_back_rounded,
          semanticLabel: 'Back',
          iconColor: AppColors.textPrimary,
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go(fallbackRoute);
            }
          },
        ),
        const SizedBox(width: 10),
        Flexible(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: BrandLockup(maxWidth: logoWidth),
          ),
        ),
        const SizedBox(width: 8),
        const Expanded(
          child: AppText(
            'Receipts',
            variant: AppTextVariant.label,
            fontSize: 14,
            color: AppColors.textSecondary,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        if (trailing != null) ...[
          const SizedBox(width: 12),
          trailing!,
        ],
      ],
    );
  }
}
