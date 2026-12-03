import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../../core/colors/app_colors.dart';
import '../../../../core/config/app_environment.dart';
import '../../../../core/dimensions/app_radius.dart';
import '../../../../core/dimensions/app_sizes.dart';
import '../../../../core/dimensions/app_spacing.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../../core/utils/extensions/context_extensions.dart';
import '../../../../core/utils/external_links.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../shared/buttons/primary_button.dart';
import '../../../../shared/buttons/secondary_button.dart';
import '../../../../shared/dialogs/app_dialog.dart';
import '../../../../shared/loaders/loading_indicator.dart';
import '../../../../shared/spacing/gaps.dart';
import '../../../../shared/widgets/app_error_widget.dart';
import '../../../../shared/widgets/app_scaffold.dart';
import '../../../../shared/widgets/app_text.dart';
import '../../domain/entities/receipt_record.dart';
import '../../domain/receipt_display_status.dart';
import '../viewmodels/receipt_detail_view_model.dart';
import '../widgets/receipt_status_pill.dart';
import '../widgets/receipts_top_bar.dart';
import '../widgets/upload_notice_banner.dart';

class ReceiptDetailScreen extends StatefulWidget {
  const ReceiptDetailScreen({super.key});

  @override
  State<ReceiptDetailScreen> createState() => _ReceiptDetailScreenState();
}

class _ReceiptDetailScreenState extends State<ReceiptDetailScreen> {
  static const double _maxContentWidth = 760;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<ReceiptDetailViewModel>().init();
    });
  }

  void _openOnWebsite(String id) {
    final base = context.read<AppEnvironment>().receiptsBaseUrl;
    final root = base.endsWith('/') ? base.substring(0, base.length - 1) : base;
    ExternalLinks.open(context, '$root/receipt/${Uri.encodeComponent(id)}');
  }

  Future<void> _reExtract(ReceiptDetailViewModel vm) async {
    final error = await vm.reExtract();
    if (!mounted) return;
    context.showSnack(
      error ?? 'Reading this receipt again. This can take a minute.',
      isError: error != null,
    );
  }

  Future<void> _delete(ReceiptDetailViewModel vm) async {
    final confirmed = await showAppDialog<bool>(
      context: context,
      title: 'Delete this receipt?',
      message: 'The receipt and its file will be removed. This cannot be undone.',
      primaryLabel: 'Delete',
      secondaryLabel: 'Cancel',
    );
    if (confirmed != true || !mounted) return;

    final error = await vm.delete();
    if (!mounted) return;
    if (error != null) {
      context.showSnack(error, isError: true);
      return;
    }
    context.showSnack('Receipt deleted');
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.receipts);
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ReceiptDetailViewModel>();
    final receipt = vm.receipt;
    final horizontal = Responsive.value<double>(
      context,
      phone: 20,
      tablet: 32,
      desktop: 40,
    );

    final Widget content;
    if (receipt == null && vm.isLoading) {
      content = const Center(
        child: LoadingIndicator(color: AppColors.accent),
      );
    } else if (receipt == null) {
      content = AppErrorWidget(
        title: 'Could not open receipt',
        message: vm.error ?? 'Please try again.',
        onRetry: vm.init,
      );
    } else {
      content = RefreshIndicator(
        color: AppColors.accent,
        onRefresh: () => vm.load(quiet: true),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics(),
          ),
          padding: EdgeInsets.fromLTRB(
            horizontal,
            AppSpacing.lg,
            horizontal,
            AppSpacing.xxl,
          ),
          children: [
            _SummaryCard(receipt: receipt),
            if (vm.isReading) ...[
              const VGap.md(),
              const UploadNoticeBanner(
                tone: NoticeTone.info,
                icon: Icons.auto_awesome_rounded,
                title: 'Reading this receipt',
                message: 'We are extracting the supplier, dates and totals. '
                    'This page updates automatically.',
              ),
            ],
            const VGap.md(),
            _PreviewCard(vm: vm),
            const VGap.md(),
            _DetailsCard(receipt: receipt),
            if (receipt.lineItems.isNotEmpty) ...[
              const VGap.md(),
              _LineItemsCard(receipt: receipt),
            ],
            const VGap.lg(),
            _Actions(
              vm: vm,
              onOpenWebsite: () => _openOnWebsite(receipt.id),
              onReExtract: () => _reExtract(vm),
              onDelete: () => _delete(vm),
            ),
          ],
        ),
      );
    }

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: Colors.transparent,
      ),
      child: AppScaffold(
        backgroundColor: AppColors.background,
        body: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: _maxContentWidth),
            child: Column(
              children: [
                Padding(
                  padding: EdgeInsets.fromLTRB(horizontal, 6, horizontal, 0),
                  child: const ReceiptsTopBar(fallbackRoute: AppRoutes.receipts),
                ),
                Expanded(child: content),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.child, this.title});

  final String? title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.card,
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title != null) ...[
            AppText(
              title!,
              variant: AppTextVariant.label,
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
            const VGap.sm(),
          ],
          child,
        ],
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.receipt});

  final ReceiptDetail receipt;

  @override
  Widget build(BuildContext context) {
    final summary = receipt.summary;
    final status = ReceiptDisplayStatus.of(summary);
    final total = summary.total;
    final detail = status.detail;

    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppText(
            summary.vendorName ??
                (summary.isReading ? 'Reading…' : 'Unknown supplier'),
            variant: AppTextVariant.title,
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
          ),
          const VGap.xxs(),
          AppText(
            total == null ? 'Total not found' : AppFormatters.money(total, summary.currency),
            variant: AppTextVariant.heading,
            fontWeight: FontWeight.w800,
            color: total == null ? AppColors.textTertiary : AppColors.textPrimary,
            fontSize: total == null ? 18 : null,
          ),
          const VGap.sm(),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xxs,
            children: [
              ReceiptStatusPill(status: status),
              if (summary.isPossibleDuplicate)
                const ReceiptStatusPill(
                  status: ReceiptDisplayStatus(
                    'Possible duplicate',
                    StatusTone.warn,
                  ),
                ),
            ],
          ),
          if (detail != null && detail.isNotEmpty) ...[
            const VGap.sm(),
            AppText(
              detail,
              variant: AppTextVariant.caption,
              color: status.tone.color,
            ),
          ],
        ],
      ),
    );
  }
}

class _PreviewCard extends StatelessWidget {
  const _PreviewCard({required this.vm});

  final ReceiptDetailViewModel vm;

  static const double _previewHeight = 340;

  @override
  Widget build(BuildContext context) {
    final file = vm.file;
    final Widget body;

    if (vm.isFileLoading && file == null) {
      body = const SizedBox(
        height: 120,
        child: Center(child: LoadingIndicator(color: AppColors.accent)),
      );
    } else if (file == null) {
      body = _PreviewMessage(
        icon: Icons.broken_image_outlined,
        message: vm.fileError ?? 'Preview unavailable.',
        actionLabel: 'Try again',
        onAction: vm.loadFile,
      );
    } else if (file.isImage) {
      body = ClipRRect(
        borderRadius: AppRadius.container,
        child: Container(
          height: _previewHeight,
          width: double.infinity,
          color: AppColors.surfaceMuted,
          child: InteractiveViewer(
            maxScale: 5,
            child: Image.memory(
              file.bytes,
              fit: BoxFit.contain,
              gaplessPlayback: true,
              semanticLabel: 'Receipt image',
              errorBuilder: (_, _, _) => const _PreviewMessage(
                icon: Icons.broken_image_outlined,
                message: 'This image could not be displayed.',
              ),
            ),
          ),
        ),
      );
    } else {
      body = _PreviewMessage(
        icon: file.isPdf
            ? Icons.picture_as_pdf_rounded
            : Icons.insert_drive_file_outlined,
        message: [
          vm.receipt?.summary.originalName ?? 'Document',
          _fileSize(file.bytes.length),
        ].join(' · '),
      );
    }

    return _Card(title: 'Original document', child: body);
  }

  static String _fileSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(0)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}

class _PreviewMessage extends StatelessWidget {
  const _PreviewMessage({
    required this.icon,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: AppRadius.container,
      ),
      child: Row(
        children: [
          Icon(icon, color: AppColors.textSecondary, size: AppSizes.iconLg),
          const HGap.sm(),
          Expanded(
            child: AppText(
              message,
              variant: AppTextVariant.caption,
              color: AppColors.textSecondary,
            ),
          ),
          if (actionLabel != null && onAction != null)
            TextButton(
              onPressed: onAction,
              child: AppText(
                actionLabel!,
                variant: AppTextVariant.label,
                color: AppColors.accent,
                fontWeight: FontWeight.w600,
              ),
            ),
        ],
      ),
    );
  }
}

class _DetailsCard extends StatelessWidget {
  const _DetailsCard({required this.receipt});

  final ReceiptDetail receipt;

  @override
  Widget build(BuildContext context) {
    final summary = receipt.summary;
    final currency = summary.currency;
    String? money(num? value) =>
        value == null ? null : AppFormatters.money(value, currency);
    String? date(DateTime? value) =>
        value == null ? null : AppFormatters.date(value);

    final rows = <(String, String?)>[
      ('Supplier', summary.vendorName),
      ('Invoice number', summary.reference),
      ('Date', date(summary.receiptDate)),
      ('Due date', date(receipt.dueDate)),
      ('Net', money(receipt.totalNet)),
      ('VAT', money(summary.tax)),
      ('Total', money(summary.total)),
      ('VAT rate', receipt.taxRate == null ? null : '${receipt.taxRate}%'),
      ('Supplier VAT number', receipt.supplierVatNumber),
      ('Supplier address', receipt.supplierAddress),
      ('Source', ReceiptDisplayStatus.channelLabel(summary.ingestChannel)),
      (
        'Uploaded',
        summary.uploadedAt == null
            ? null
            : AppFormatters.dateTime(summary.uploadedAt!),
      ),
      ('File', summary.originalName),
    ];

    return _Card(
      title: 'Details',
      child: Column(
        children: [
          for (final (label, value) in rows)
            _DetailRow(label: label, value: value),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String? value;

  static const double _labelWidth = 140;

  @override
  Widget build(BuildContext context) {
    final missing = value == null || value!.trim().isEmpty;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: _labelWidth,
            child: AppText(
              label,
              variant: AppTextVariant.caption,
              color: AppColors.textSecondary,
            ),
          ),
          Expanded(
            child: AppText(
              missing ? '—' : value!,
              variant: AppTextVariant.caption,
              color: missing ? AppColors.textTertiary : AppColors.textPrimary,
              fontWeight: FontWeight.w600,
              textAlign: TextAlign.end,
            ),
          ),
        ],
      ),
    );
  }
}

class _LineItemsCard extends StatelessWidget {
  const _LineItemsCard({required this.receipt});

  final ReceiptDetail receipt;

  @override
  Widget build(BuildContext context) {
    final currency = receipt.summary.currency;
    final lines = receipt.lineItems;
    return _Card(
      title: 'Line items (${lines.length})',
      child: Column(
        children: [
          for (var i = 0; i < lines.length; i++) ...[
            if (i > 0) const Divider(height: AppSpacing.lg),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppText(
                        lines[i].description ?? 'Item',
                        variant: AppTextVariant.caption,
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                      const VGap.xxs(),
                      AppText(
                        [
                          '${lines[i].quantity} × '
                              '${AppFormatters.money(lines[i].unitAmount, currency)}',
                          if (lines[i].accountCode?.isNotEmpty ?? false)
                            'Account ${lines[i].accountCode}',
                        ].join(' · '),
                        variant: AppTextVariant.caption,
                        color: AppColors.textSecondary,
                      ),
                    ],
                  ),
                ),
                const HGap.sm(),
                AppText(
                  AppFormatters.money(lines[i].lineAmount, currency),
                  variant: AppTextVariant.caption,
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _Actions extends StatelessWidget {
  const _Actions({
    required this.vm,
    required this.onOpenWebsite,
    required this.onReExtract,
    required this.onDelete,
  });

  final ReceiptDetailViewModel vm;
  final VoidCallback onOpenWebsite;
  final VoidCallback onReExtract;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const AppText(
          'Edit, code and publish this receipt to your accounting software '
          'on the FinanceBee website.',
          variant: AppTextVariant.caption,
          color: AppColors.textSecondary,
          textAlign: TextAlign.center,
        ),
        const VGap.sm(),
        PrimaryButton(
          label: 'Open on website',
          icon: Icons.open_in_new_rounded,
          backgroundColor: AppColors.accent,
          foregroundColor: Colors.white,
          onPressed: onOpenWebsite,
        ),
        const VGap.sm(),
        Row(
          children: [
            Expanded(
              child: SecondaryButton(
                label: 'Read again',
                icon: Icons.refresh_rounded,
                expanded: true,
                borderColor: AppColors.border,
                isLoading: vm.isReExtracting,
                isEnabled: vm.canAct && !vm.isReading,
                onPressed: onReExtract,
              ),
            ),
            const HGap.sm(),
            Expanded(
              child: SecondaryButton(
                label: 'Delete',
                icon: Icons.delete_outline_rounded,
                expanded: true,
                borderColor: AppColors.error.withValues(alpha: 0.4),
                foregroundColor: AppColors.error,
                isLoading: vm.isDeleting,
                isEnabled: vm.canAct,
                onPressed: onDelete,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
