import 'package:flutter/material.dart';

import '../../core/colors/app_colors.dart';
import '../../core/utils/responsive.dart';
import 'app_text.dart';

/// Eyebrow + heading + optional subtitle block used at the top of pages.
class PageHeader extends StatelessWidget {
  const PageHeader({
    super.key,
    required this.title,
    this.eyebrow,
    this.subtitle,
    this.titleSize,
    this.trailing,
    this.eyebrowTrailing,
  });

  final String title;
  final String? eyebrow;
  final String? subtitle;
  final double? titleSize;
  final Widget? trailing;

  /// Small widget (e.g. a plan chip) shown on the eyebrow line.
  final Widget? eyebrowTrailing;

  @override
  Widget build(BuildContext context) {
    final size = titleSize ??
        Responsive.value<double>(context, phone: 24, tablet: 28, desktop: 30);

    final text = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (eyebrow != null) ...[
          if (eyebrowTrailing == null)
            AppText(eyebrow!, variant: AppTextVariant.eyebrow)
          else
            Row(
              children: [
                Flexible(
                  child: AppText(
                    eyebrow!,
                    variant: AppTextVariant.eyebrow,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                eyebrowTrailing!,
              ],
            ),
          const SizedBox(height: 4),
        ],
        AppText(
          title,
          variant: AppTextVariant.heading,
          fontSize: size,
          height: 1.15,
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 6),
          AppText(
            subtitle!,
            variant: AppTextVariant.bodySecondary,
            color: AppColors.textSecondary,
          ),
        ],
      ],
    );

    if (trailing == null) return text;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(child: text),
        const SizedBox(width: 12),
        trailing!,
      ],
    );
  }
}
