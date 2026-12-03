import 'package:flutter/material.dart';

import '../../../../core/colors/app_colors.dart';
import '../../../../core/dimensions/app_radius.dart';
import '../../../../core/dimensions/app_sizes.dart';
import '../../../../core/dimensions/app_spacing.dart';
import '../../../../shared/spacing/gaps.dart';
import '../../../../shared/widgets/app_text.dart';
import '../../domain/entities/receipt_inbox.dart';

/// Horizontally scrollable inbox tabs with counts from `/receipts/stats`.
class InboxTabBar extends StatelessWidget {
  const InboxTabBar({
    super.key,
    required this.selected,
    required this.stats,
    required this.onSelected,
  });

  final ReceiptInboxTab selected;
  final ReceiptStats? stats;
  final ValueChanged<ReceiptInboxTab> onSelected;

  static const double height = AppSizes.buttonHeightCompact;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: ReceiptInboxTab.values.length,
        separatorBuilder: (_, _) => const HGap.xs(),
        itemBuilder: (context, index) {
          final tab = ReceiptInboxTab.values[index];
          final stats = this.stats;
          return _TabChip(
            label: tab.label,
            count: stats == null ? null : tab.countFrom(stats),
            selected: tab == selected,
            onTap: () => onSelected(tab),
          );
        },
      ),
    );
  }
}

class _TabChip extends StatelessWidget {
  const _TabChip({
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final int? count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final foreground = selected ? Colors.white : AppColors.textPrimary;
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected ? AppColors.navy : AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.pill),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadius.pill),
              border: Border.all(
                color: selected ? AppColors.navy : AppColors.border,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                AppText(
                  label,
                  variant: AppTextVariant.label,
                  fontSize: 14,
                  color: foreground,
                  fontWeight: FontWeight.w600,
                ),
                if (count != null && count! > 0) ...[
                  const HGap.xs(),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.xs,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: selected
                          ? Colors.white.withValues(alpha: 0.2)
                          : AppColors.surfaceMuted,
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                    ),
                    child: AppText(
                      '$count',
                      variant: AppTextVariant.caption,
                      color: foreground,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
