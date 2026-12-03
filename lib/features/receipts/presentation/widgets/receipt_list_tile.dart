import 'package:flutter/material.dart';

import '../../../../core/colors/app_colors.dart';
import '../../../../core/dimensions/app_radius.dart';
import '../../../../core/dimensions/app_sizes.dart';
import '../../../../core/dimensions/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/spacing/gaps.dart';
import '../../../../shared/widgets/app_text.dart';
import '../../domain/entities/receipt_record.dart';
import '../../domain/receipt_display_status.dart';
import 'receipt_status_pill.dart';

class ReceiptListTile extends StatelessWidget {
  const ReceiptListTile({super.key, required this.receipt, required this.onTap});

  final ReceiptSummary receipt;
  final VoidCallback onTap;

  static const double _thumbSize = 44;

  @override
  Widget build(BuildContext context) {
    final status = ReceiptDisplayStatus.of(receipt);
    final reading = status.tone == StatusTone.info;
    final vendor = receipt.vendorName;
    final total = receipt.total;

    return Material(
      color: AppColors.surface,
      borderRadius: AppRadius.card,
      child: InkWell(
        borderRadius: AppRadius.card,
        onTap: onTap,
        child: Ink(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            borderRadius: AppRadius.card,
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              _FileThumb(isPdf: receipt.isPdf, size: _thumbSize),
              const HGap.sm(),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppText(
                      vendor ?? (reading ? 'Reading…' : 'Unknown supplier'),
                      variant: AppTextVariant.label,
                      fontWeight: FontWeight.w700,
                      color: vendor == null && !reading
                          ? AppColors.warning
                          : AppColors.textPrimary,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const VGap.xxs(),
                    AppText(
                      _subtitle(),
                      variant: AppTextVariant.caption,
                      color: AppColors.textSecondary,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const VGap.xs(),
                    Wrap(
                      spacing: AppSpacing.xs,
                      runSpacing: AppSpacing.xxs,
                      children: [
                        ReceiptStatusPill(status: status),
                        if (receipt.isPossibleDuplicate)
                          const ReceiptStatusPill(
                            status: ReceiptDisplayStatus(
                              'Possible duplicate',
                              StatusTone.warn,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const HGap.sm(),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  AppText(
                    total == null ? '—' : AppFormatters.money(total, receipt.currency),
                    variant: AppTextVariant.label,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                  const VGap.xxs(),
                  const Icon(
                    Icons.chevron_right_rounded,
                    size: AppSizes.iconMd,
                    color: AppColors.iconMuted,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _subtitle() {
    final date = receipt.receiptDate;
    final parts = [
      if (date != null) AppFormatters.date(date),
      if (receipt.reference?.isNotEmpty ?? false) receipt.reference!,
      ReceiptDisplayStatus.channelLabel(receipt.ingestChannel),
    ];
    return parts.join(' · ');
  }
}

class _FileThumb extends StatelessWidget {
  const _FileThumb({required this.isPdf, required this.size});

  final bool isPdf;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: isPdf ? AppColors.errorSurface : AppColors.accentSoft,
        borderRadius: AppRadius.container,
      ),
      child: Icon(
        isPdf ? Icons.picture_as_pdf_rounded : Icons.receipt_long_rounded,
        color: isPdf ? AppColors.error : AppColors.accent,
        size: AppSizes.iconLg,
      ),
    );
  }
}
