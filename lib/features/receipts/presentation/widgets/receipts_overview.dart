import 'package:flutter/material.dart';

import '../../../../core/colors/app_colors.dart';
import '../../../../core/dimensions/app_radius.dart';
import '../../../../core/dimensions/app_sizes.dart';
import '../../../../core/dimensions/app_spacing.dart';
import '../../../../shared/spacing/gaps.dart';
import '../../../../shared/widgets/app_text.dart';
import '../../domain/entities/accounting_connection.dart';
import '../../domain/entities/receipt_inbox.dart';
import 'upload_notice_banner.dart';

/// Accounting connection state shown above the upload area.
class AccountingConnectionStrip extends StatelessWidget {
  const AccountingConnectionStrip({
    super.key,
    required this.connection,
    required this.onConnect,
  });

  final AccountingConnection? connection;
  final VoidCallback onConnect;

  @override
  Widget build(BuildContext context) {
    final connection = this.connection;
    if (connection == null) return const SizedBox.shrink();

    if (connection.connected) {
      final company = connection.companyName;
      return Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: AppColors.successSurface,
          borderRadius: AppRadius.card,
          border: Border.all(color: AppColors.successBorder),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.check_circle_rounded,
              color: AppColors.success,
              size: AppSizes.iconMd,
            ),
            const HGap.xs(),
            Expanded(
              child: AppText(
                company == null
                    ? 'Connected to ${connection.providerLabel}'
                    : 'Connected to ${connection.providerLabel} · $company',
                variant: AppTextVariant.caption,
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w600,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      );
    }

    return UploadNoticeBanner(
      title: connection.needsReconnect
          ? 'Reconnect ${connection.providerLabel}'
          : 'Accounting software not connected',
      message:
          connection.message ??
          'Your accounting system is not connected, so nothing can be '
              'published yet. You can still upload and read receipts.',
      actionLabel: connection.needsReconnect ? 'Reconnect' : 'Connect',
      onAction: onConnect,
      icon: Icons.link_off_rounded,
    );
  }
}

/// Headline numbers from `/receipts/stats`.
class ReceiptStatsRow extends StatelessWidget {
  const ReceiptStatsRow({super.key, required this.stats});

  final ReceiptStats? stats;

  @override
  Widget build(BuildContext context) {
    final stats = this.stats;
    if (stats == null) return const SizedBox.shrink();
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: _StatCard(
              label: 'To review',
              value: stats.toReview,
              color: AppColors.warning,
            ),
          ),
          const HGap.sm(),
          Expanded(
            child: _StatCard(
              label: 'Ready',
              value: stats.ready,
              color: AppColors.success,
            ),
          ),
          const HGap.sm(),
          Expanded(
            child: _StatCard(
              label: 'Published this month',
              value: stats.publishedThisMonth,
              color: AppColors.accent,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final int value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.card,
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppText(
            '$value',
            variant: AppTextVariant.title,
            fontWeight: FontWeight.w800,
            color: color,
          ),
          const VGap.xxs(),
          AppText(
            label,
            variant: AppTextVariant.caption,
            color: AppColors.textSecondary,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
