import 'package:flutter/material.dart';

import '../../../../core/colors/app_colors.dart';
import '../../../../core/dimensions/app_radius.dart';
import '../../../../core/dimensions/app_sizes.dart';
import '../../../../core/dimensions/app_spacing.dart';
import '../../../../shared/spacing/gaps.dart';
import '../../../../shared/widgets/app_text.dart';
import '../../domain/entities/receipt_status.dart';
import '../../domain/receipt_file_policy.dart';
import '../viewmodels/receipt_upload_view_model.dart';

class UploadItemTile extends StatelessWidget {
  const UploadItemTile({
    super.key,
    required this.item,
    required this.onRetry,
    required this.onCancel,
    required this.onRemove,
  });

  final ReceiptUploadItem item;
  final VoidCallback onRetry;
  final VoidCallback onCancel;
  final VoidCallback onRemove;

  static const double _thumbSize = 44;
  static const double _progressHeight = 4;

  @override
  Widget build(BuildContext context) {
    final chip = _StatusChipData.of(item);
    final showProgress = item.phase == UploadPhase.uploading ||
        item.phase == UploadPhase.processing;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.card,
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: _thumbSize,
                height: _thumbSize,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: item.file.isPdf
                      ? AppColors.errorSurface
                      : AppColors.accentSoft,
                  borderRadius: AppRadius.container,
                ),
                child: Icon(
                  item.file.isPdf
                      ? Icons.picture_as_pdf_rounded
                      : Icons.receipt_long_rounded,
                  color: item.file.isPdf ? AppColors.error : AppColors.accent,
                  size: AppSizes.iconLg,
                ),
              ),
              const HGap.sm(),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppText(
                      item.file.name,
                      variant: AppTextVariant.label,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const VGap.xxs(),
                    Row(
                      children: [
                        _StatusChip(data: chip),
                        const HGap.xs(),
                        Flexible(
                          child: AppText(
                            _subtitle(),
                            variant: AppTextVariant.caption,
                            color: AppColors.textSecondary,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              _TrailingAction(
                item: item,
                onRetry: onRetry,
                onCancel: onCancel,
                onRemove: onRemove,
              ),
            ],
          ),
          if (showProgress) ...[
            const VGap.sm(),
            ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.pill),
              child: LinearProgressIndicator(
                minHeight: _progressHeight,
                value: item.phase == UploadPhase.uploading ? item.progress : null,
                color: chip.color,
                backgroundColor: AppColors.surfaceMuted,
              ),
            ),
          ],
          if (item.message != null) ...[
            const VGap.sm(),
            AppText(
              item.message!,
              variant: AppTextVariant.caption,
              color: item.phase == UploadPhase.failed
                  ? AppColors.error
                  : AppColors.textSecondary,
              height: 1.4,
            ),
          ],
        ],
      ),
    );
  }

  String _subtitle() {
    final size = ReceiptFilePolicy.formatBytes(item.file.sizeBytes);
    return switch (item.phase) {
      UploadPhase.uploading => '$size · ${(item.progress * 100).round()}%',
      UploadPhase.processing => '$size · Reading receipt…',
      _ => size,
    };
  }
}

class _TrailingAction extends StatelessWidget {
  const _TrailingAction({
    required this.item,
    required this.onRetry,
    required this.onCancel,
    required this.onRemove,
  });

  final ReceiptUploadItem item;
  final VoidCallback onRetry;
  final VoidCallback onCancel;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final (IconData icon, String tooltip, VoidCallback onPressed)? action =
        switch (item.phase) {
      UploadPhase.queued || UploadPhase.uploading => (
          Icons.close_rounded,
          'Cancel upload',
          onCancel,
        ),
      _ when item.canRetry => (Icons.refresh_rounded, 'Retry', onRetry),
      UploadPhase.processing => null,
      _ => (Icons.delete_outline_rounded, 'Remove', onRemove),
    };
    if (action == null) return const SizedBox.shrink();

    return IconButton(
      onPressed: action.$3,
      tooltip: action.$2,
      icon: Icon(action.$1, size: AppSizes.iconMd),
      color: AppColors.textSecondary,
      constraints: const BoxConstraints(
        minWidth: AppSizes.minTouchTarget,
        minHeight: AppSizes.minTouchTarget,
      ),
    );
  }
}

class _StatusChipData {
  const _StatusChipData(this.label, this.color);

  factory _StatusChipData.of(ReceiptUploadItem item) {
    return switch (item.phase) {
      UploadPhase.queued => const _StatusChipData('Queued', AppColors.textTertiary),
      UploadPhase.uploading => const _StatusChipData('Uploading', AppColors.launch),
      UploadPhase.processing =>
        const _StatusChipData('Processing', AppColors.warning),
      UploadPhase.completed => _StatusChipData(
          item.status?.label ?? 'Uploaded',
          AppColors.success,
        ),
      UploadPhase.duplicate =>
        const _StatusChipData('Already uploaded', AppColors.accent),
      UploadPhase.failed => _StatusChipData(
          item.status?.isFailure == true
              ? ReceiptProcessingStatus.error.label
              : 'Not uploaded',
          AppColors.error,
        ),
      UploadPhase.cancelled =>
        const _StatusChipData('Cancelled', AppColors.textTertiary),
    };
  }

  final String label;
  final Color color;
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.data});

  final _StatusChipData data;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xs,
        vertical: AppSpacing.xxs,
      ),
      decoration: BoxDecoration(
        color: data.color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: AppText(
        data.label,
        variant: AppTextVariant.caption,
        color: data.color,
        fontWeight: FontWeight.w700,
        maxLines: 1,
      ),
    );
  }
}
