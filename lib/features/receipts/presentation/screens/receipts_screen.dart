import 'dart:async';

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
import '../../../../core/utils/responsive.dart';
import '../../../../shared/dialogs/app_dialog.dart';
import '../../../../shared/loaders/loading_indicator.dart';
import '../../../../shared/spacing/gaps.dart';
import '../../../../shared/textfields/app_text_field.dart';
import '../../../../shared/widgets/app_scaffold.dart';
import '../../../../shared/widgets/app_text.dart';
import '../../../../shared/widgets/page_header.dart';
import '../../domain/entities/receipt_inbox.dart';
import '../services/receipt_file_picker.dart';
import '../viewmodels/receipt_inbox_view_model.dart';
import '../viewmodels/receipt_upload_view_model.dart';
import '../viewmodels/workspace_controller.dart';
import '../widgets/inbox_tab_bar.dart';
import '../widgets/receipt_list_tile.dart';
import '../widgets/receipts_overview.dart';
import '../widgets/receipts_top_bar.dart';
import '../widgets/upload_item_tile.dart';
import '../widgets/upload_notice_banner.dart';
import '../widgets/upload_source_panel.dart';
import '../widgets/workspace_picker_sheet.dart';
import '../widgets/workspace_selector_chip.dart';

/// Receipts home: upload area on top, the receipts inbox underneath.
class ReceiptsScreen extends StatefulWidget {
  const ReceiptsScreen({super.key});

  @override
  State<ReceiptsScreen> createState() => _ReceiptsScreenState();
}

class _ReceiptsScreenState extends State<ReceiptsScreen>
    with WidgetsBindingObserver {
  static const double _maxContentWidth = 760;
  static const double _loadMoreThreshold = 480;

  final TextEditingController _searchController = TextEditingController();
  ReceiptInboxViewModel? _inbox;
  bool _receiptsBootstrapped = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _bootstrap());
  }

  /// Load companies first so every receipts call can send `X-Workspace-Id`.
  Future<void> _bootstrap() async {
    if (!mounted) return;
    final workspace = context.read<WorkspaceController>();
    final upload = context.read<ReceiptUploadViewModel>();
    final inbox = context.read<ReceiptInboxViewModel>();
    _inbox ??= inbox..addListener(_onInboxChanged);

    await workspace.load();
    if (!mounted) return;

    if (workspace.needsSelection) {
      await _chooseCompany(workspace, reloadReceipts: false);
      if (!mounted) return;
    }

    if (workspace.canOperate && !_receiptsBootstrapped) {
      _receiptsBootstrapped = true;
      await Future.wait([upload.loadProfile(), inbox.init()]);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _inbox?.removeListener(_onInboxChanged);
    _searchController.dispose();
    super.dispose();
  }

  /// Website re-checks the accounting connection when the tab regains focus.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _inbox?.loadConnection();
  }

  void _onInboxChanged() {
    final inbox = _inbox;
    if (inbox == null || !mounted || !inbox.takeOnboardingRequest()) return;
    context.go(AppRoutes.chooseAccountingSoftware);
  }

  Future<void> _pick(ReceiptUploadViewModel vm, ReceiptSource source) async {
    final workspace = context.read<WorkspaceController>();
    // Multi-company: selected public_id must be set so upload sends
    // X-Workspace-Id. Single-tenant (unsupported) skips the header.
    if (workspace.phase != WorkspacePhase.unsupported) {
      if (!workspace.canOperate || workspace.selected == null) {
        if (workspace.workspaces.isNotEmpty) {
          await _chooseCompany(workspace);
          if (!mounted || workspace.selected == null) return;
        } else {
          context.showSnack(
            workspace.error ??
                'Choose a company before uploading receipts.',
            isError: true,
          );
          return;
        }
      }
    }

    final problem = await vm.pickAndUpload(source);
    if (problem == null || !mounted) return;
    if (!problem.canOpenSettings) {
      context.showSnack(problem.message, isError: true);
      return;
    }
    final open = await showAppDialog<bool>(
      context: context,
      title: problem.title ?? 'Permission needed',
      message: problem.message,
      primaryLabel: 'Open Settings',
      secondaryLabel: 'Not now',
    );
    if (open == true) await vm.openSettings();
  }

  Future<void> _chooseCompany(
    WorkspaceController workspace, {
    bool reloadReceipts = true,
  }) async {
    if (workspace.workspaces.isEmpty && workspace.phase == WorkspacePhase.error) {
      await workspace.load(force: true);
      if (!mounted) return;
    }
    if (workspace.workspaces.isEmpty) {
      context.showSnack(
        workspace.error ?? 'No companies are available for this account.',
        isError: true,
      );
      return;
    }

    final previousId = workspace.selected?.publicId;
    final chosen = await showWorkspacePicker(
      context,
      workspaces: workspace.workspaces,
      selectedPublicId: previousId,
    );
    if (chosen == null || !mounted) return;

    await workspace.select(chosen);
    if (!mounted) return;

    final changed = previousId != chosen.publicId;
    if (!_receiptsBootstrapped) {
      _receiptsBootstrapped = true;
      await Future.wait([
        context.read<ReceiptUploadViewModel>().loadProfile(),
        context.read<ReceiptInboxViewModel>().init(),
      ]);
      return;
    }
    if (reloadReceipts && changed) {
      await Future.wait([
        context.read<ReceiptUploadViewModel>().loadProfile(),
        context.read<ReceiptInboxViewModel>().refresh(),
        context.read<ReceiptInboxViewModel>().loadConnection(),
      ]);
    }
  }

  void _openUpgrade(UploadBlock block) {
    ExternalLinks.open(
      context,
      block.upgradeUrl ?? context.read<AppEnvironment>().pricingUrl,
    );
  }

  Future<void> _openConnect() async {
    await context.push(AppRoutes.chooseAccountingSoftware);
    if (mounted) unawaited(context.read<ReceiptInboxViewModel>().loadConnection());
  }

  Future<void> _openReceipt(String id) async {
    await context.push(AppRoutes.receiptDetail(id));
  }

  Future<void> _refresh() async {
    final workspace = context.read<WorkspaceController>();
    final inbox = context.read<ReceiptInboxViewModel>();
    await workspace.load(force: true);
    if (!mounted) return;
    if (!workspace.canOperate) return;
    await Future.wait([
      context.read<ReceiptUploadViewModel>().loadProfile(),
      inbox.refresh(),
      inbox.loadConnection(),
    ]);
  }

  bool _onScroll(ScrollNotification notification) {
    if (notification.metrics.axis == Axis.vertical &&
        notification.metrics.extentAfter < _loadMoreThreshold) {
      context.read<ReceiptInboxViewModel>().loadMore();
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final upload = context.watch<ReceiptUploadViewModel>();
    final inbox = context.watch<ReceiptInboxViewModel>();
    final workspace = context.watch<WorkspaceController>();
    final horizontal = Responsive.value<double>(
      context,
      phone: 20,
      tablet: 32,
      desktop: 40,
    );
    final padding = EdgeInsets.symmetric(horizontal: horizontal);
    final uploads = upload.items;
    final canUpload = upload.canPick && workspace.canOperate;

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
            child: NotificationListener<ScrollNotification>(
              onNotification: _onScroll,
              child: RefreshIndicator(
                color: AppColors.accent,
                onRefresh: _refresh,
                child: CustomScrollView(
                  physics: const AlwaysScrollableScrollPhysics(
                    parent: BouncingScrollPhysics(),
                  ),
                  slivers: [
                    SliverPadding(
                      padding: EdgeInsets.fromLTRB(horizontal, 6, horizontal, 0),
                      sliver: SliverList.list(
                        children: [
                          ReceiptsTopBar(
                            trailing: WorkspaceSelectorChip(
                              controller: workspace,
                              onTap: () => _chooseCompany(workspace),
                            ),
                          ),
                          const SizedBox(height: 18),
                          const _Header(),
                          const SizedBox(height: 20),
                          if (workspace.phase == WorkspacePhase.loading)
                            const Padding(
                              padding: EdgeInsets.only(bottom: AppSpacing.md),
                              child: Center(
                                child: LoadingIndicator(color: AppColors.accent),
                              ),
                            ),
                          if (workspace.needsSelection) ...[
                            UploadNoticeBanner(
                              tone: NoticeTone.warning,
                              title: 'Choose a company',
                              message:
                                  'Pick which company these receipts belong to '
                                  'before you upload or review them.',
                              actionLabel: 'Choose company',
                              onAction: () => _chooseCompany(workspace),
                            ),
                            const VGap.md(),
                          ],
                          if (workspace.phase == WorkspacePhase.empty) ...[
                            UploadNoticeBanner(
                              tone: NoticeTone.error,
                              title: 'No companies available',
                              message:
                                  'Add a company on the FinanceBee website first, '
                                  'then pull to refresh here. The app only lists '
                                  'companies — it does not create them.',
                              actionLabel: 'Try again',
                              onAction: () => workspace.load(force: true),
                            ),
                            const VGap.md(),
                          ],
                          if (workspace.phase == WorkspacePhase.error) ...[
                            UploadNoticeBanner(
                              tone: NoticeTone.error,
                              title: 'Could not load companies',
                              message: workspace.error ??
                                  'Check your connection and try again.',
                              actionLabel: 'Try again',
                              onAction: () => _bootstrap(),
                            ),
                            const VGap.md(),
                          ],
                          if (inbox.connection != null) ...[
                            AccountingConnectionStrip(
                              connection: inbox.connection,
                              onConnect: _openConnect,
                            ),
                            const VGap.md(),
                          ],
                          ..._notices(upload),
                          if (workspace.phase == WorkspacePhase.ready &&
                              workspace.selected != null) ...[
                            _SendingToCompanyBar(
                              companyName: workspace.selected!.name,
                              canChange: workspace.workspaces.length > 1,
                              onChange: () => _chooseCompany(workspace),
                            ),
                            const VGap.sm(),
                          ],
                          UploadSourcePanel(
                            enabled: canUpload || workspace.needsSelection,
                            onSelected: (source) => _pick(upload, source),
                          ),
                          const VGap.sm(),
                          _AcceptedFilesHint(text: upload.acceptedFilesHint),
                          if (uploads.isNotEmpty) ...[
                            const VGap.xl(),
                            _SectionHeader(
                              title: 'Uploading now',
                              count: uploads.length,
                              actionLabel:
                                  upload.hasFinishedItems ? 'Clear finished' : null,
                              onAction: upload.clearFinished,
                            ),
                            const VGap.sm(),
                          ],
                        ],
                      ),
                    ),
                    if (uploads.isNotEmpty)
                      SliverPadding(
                        padding: padding,
                        sliver: SliverList.separated(
                          itemCount: uploads.length,
                          separatorBuilder: (_, _) => const VGap.sm(),
                          itemBuilder: (context, index) {
                            final item = uploads[index];
                            return UploadItemTile(
                              key: ValueKey(item.localId),
                              item: item,
                              onRetry: () => upload.retry(item),
                              onCancel: () => upload.cancel(item),
                              onRemove: () => upload.remove(item),
                            );
                          },
                        ),
                      ),
                    SliverPadding(
                      padding: EdgeInsets.fromLTRB(
                        horizontal,
                        AppSpacing.xl,
                        horizontal,
                        AppSpacing.md,
                      ),
                      sliver: SliverList.list(
                        children: [
                          _SectionHeader(
                            title: 'Your receipts',
                            count: inbox.isLoading ? null : inbox.total,
                          ),
                          const VGap.md(),
                          ReceiptStatsRow(stats: inbox.stats),
                          if (inbox.stats != null) const VGap.md(),
                          _SearchField(
                            controller: _searchController,
                            onChanged: inbox.updateSearch,
                          ),
                          const VGap.md(),
                          InboxTabBar(
                            selected: inbox.tab,
                            stats: inbox.stats,
                            onSelected: inbox.selectTab,
                          ),
                        ],
                      ),
                    ),
                    ..._inboxSlivers(inbox, padding),
                    const SliverToBoxAdapter(child: VGap.xxl()),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _inboxSlivers(ReceiptInboxViewModel inbox, EdgeInsets padding) {
    if (inbox.isLoading && inbox.items.isEmpty) {
      return const [
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: AppSpacing.xl),
            child: Center(
              child: LoadingIndicator(color: AppColors.accent),
            ),
          ),
        ),
      ];
    }

    final error = inbox.error;
    if (error != null) {
      return [
        SliverPadding(
          padding: padding,
          sliver: SliverToBoxAdapter(
            child: UploadNoticeBanner(
              tone: NoticeTone.error,
              title: 'Could not load receipts',
              message: error,
              actionLabel: 'Try again',
              onAction: inbox.refresh,
            ),
          ),
        ),
      ];
    }

    if (inbox.isEmpty) {
      return [
        SliverPadding(
          padding: padding,
          sliver: SliverToBoxAdapter(
            child: _InboxEmpty(
              tab: inbox.tab,
              searching: inbox.search.trim().isNotEmpty,
            ),
          ),
        ),
      ];
    }

    final items = inbox.items;
    return [
      SliverPadding(
        padding: padding,
        sliver: SliverList.separated(
          itemCount: items.length,
          separatorBuilder: (_, _) => const VGap.sm(),
          itemBuilder: (context, index) {
            final receipt = items[index];
            return ReceiptListTile(
              key: ValueKey(receipt.id),
              receipt: receipt,
              onTap: () => _openReceipt(receipt.id),
            );
          },
        ),
      ),
      SliverPadding(
        padding: padding,
        sliver: SliverToBoxAdapter(child: _LoadMoreFooter(inbox: inbox)),
      ),
    ];
  }

  List<Widget> _notices(ReceiptUploadViewModel vm) {
    final block = vm.block;
    if (block != null) {
      return [
        UploadNoticeBanner(
          title: block.title,
          message: block.message,
          actionLabel: block.offersUpgrade ? 'View plans' : null,
          onAction: () => _openUpgrade(block),
        ),
        const VGap.md(),
      ];
    }
    if (vm.profileState == ProfileState.unavailable) {
      return [
        UploadNoticeBanner(
          tone: NoticeTone.info,
          title: 'Could not check your plan',
          message: vm.profileError ?? 'Please try again in a moment.',
          actionLabel: 'Try again',
          onAction: vm.loadProfile,
        ),
        const VGap.md(),
      ];
    }
    return const [];
  }
}

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    return const PageHeader(
      eyebrow: 'Inbox',
      title: 'Upload receipts',
      subtitle:
          'Select a company, then snap or pick a receipt. Uploads include that '
          'company’s id so they file in the right place.',
    );
  }
}

/// Shows the selected company; Change opens the list (no add-in-app).
class _SendingToCompanyBar extends StatelessWidget {
  const _SendingToCompanyBar({
    required this.companyName,
    required this.canChange,
    required this.onChange,
  });

  final String companyName;
  final bool canChange;
  final VoidCallback onChange;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.accentSoft,
      borderRadius: AppRadius.card,
      child: InkWell(
        onTap: canChange ? onChange : null,
        borderRadius: AppRadius.card,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          child: Row(
            children: [
              const Icon(
                Icons.apartment_rounded,
                size: 18,
                color: AppColors.accent,
              ),
              const HGap.sm(),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const AppText(
                      'Uploading for',
                      variant: AppTextVariant.caption,
                      color: AppColors.textSecondary,
                    ),
                    AppText(
                      companyName,
                      variant: AppTextVariant.label,
                      fontWeight: FontWeight.w700,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              if (canChange)
                TextButton(
                  onPressed: onChange,
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.accent,
                    padding: EdgeInsets.zero,
                    minimumSize: const Size(0, AppSizes.buttonHeightCompact),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: const AppText(
                    'Change',
                    variant: AppTextVariant.label,
                    color: AppColors.accent,
                    fontWeight: FontWeight.w700,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AcceptedFilesHint extends StatelessWidget {
  const _AcceptedFilesHint({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Icon(
          Icons.verified_user_outlined,
          size: AppSizes.iconSm,
          color: AppColors.textTertiary,
        ),
        const HGap.xs(),
        Expanded(
          child: AppText(
            text,
            variant: AppTextVariant.caption,
            color: AppColors.textTertiary,
          ),
        ),
      ],
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.title,
    this.count,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final int? count;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Flexible(
          child: AppText(
            title,
            variant: AppTextVariant.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        if (count != null) ...[
          const HGap.xs(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: AppColors.accentSoft,
              borderRadius: BorderRadius.circular(AppRadius.pill),
            ),
            child: AppText(
              '$count',
              variant: AppTextVariant.caption,
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppColors.accentPressed,
            ),
          ),
        ],
        const Spacer(),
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
    );
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField({required this.controller, required this.onChanged});

  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: controller,
      builder: (context, value, _) {
        return AppTextField(
          controller: controller,
          hintText: 'Search supplier, invoice number or file',
          prefixIcon: Icons.search_rounded,
          textInputAction: TextInputAction.search,
          semanticLabel: 'Search receipts',
          autocorrect: false,
          onChanged: onChanged,
          onSubmitted: (_) => context.hideKeyboard(),
          suffixIcon: value.text.isEmpty
              ? null
              : IconButton(
                  tooltip: 'Clear search',
                  icon: const Icon(
                    Icons.close_rounded,
                    size: AppSizes.iconMd,
                    color: AppColors.iconMuted,
                  ),
                  onPressed: () {
                    controller.clear();
                    onChanged('');
                  },
                ),
        );
      },
    );
  }
}

class _InboxEmpty extends StatelessWidget {
  const _InboxEmpty({required this.tab, required this.searching});

  final ReceiptInboxTab tab;
  final bool searching;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.xl,
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.card,
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: AppColors.accentSoft,
              borderRadius: AppRadius.featureAvatar,
            ),
            child: Icon(
              searching ? Icons.search_off_rounded : Icons.inbox_outlined,
              size: 28,
              color: AppColors.accent,
            ),
          ),
          const VGap.sm(),
          AppText(
            searching ? 'No matching receipts' : tab.emptyTitle,
            variant: AppTextVariant.label,
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
            textAlign: TextAlign.center,
          ),
          const VGap.xxs(),
          AppText(
            searching
                ? 'Try a different supplier name or invoice number.'
                : tab.emptyBody,
            variant: AppTextVariant.caption,
            color: AppColors.textSecondary,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _LoadMoreFooter extends StatelessWidget {
  const _LoadMoreFooter({required this.inbox});

  final ReceiptInboxViewModel inbox;

  @override
  Widget build(BuildContext context) {
    if (inbox.isLoadingMore) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: AppSpacing.lg),
        child: Center(
          child: LoadingIndicator(size: 20, color: AppColors.accent),
        ),
      );
    }
    final error = inbox.loadMoreError;
    if (error != null) {
      return Padding(
        padding: const EdgeInsets.only(top: AppSpacing.md),
        child: UploadNoticeBanner(
          tone: NoticeTone.error,
          title: 'Could not load more receipts',
          message: error,
          actionLabel: 'Try again',
          onAction: inbox.loadMore,
        ),
      );
    }
    if (inbox.hasMore) {
      return Padding(
        padding: const EdgeInsets.only(top: AppSpacing.sm),
        child: Center(
          child: TextButton(
            onPressed: inbox.loadMore,
            child: const AppText(
              'Load more',
              variant: AppTextVariant.label,
              color: AppColors.accent,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      );
    }
    return const SizedBox.shrink();
  }
}
