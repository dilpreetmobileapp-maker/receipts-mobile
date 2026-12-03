import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../../core/colors/app_colors.dart';
import '../../../../core/common/result.dart';
import '../../../../core/config/app_environment.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/dimensions/app_radius.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../../core/typography/app_typography.dart';
import '../../../../core/utils/extensions/context_extensions.dart';
import '../../../../core/utils/external_links.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../shared/brand/brand_mark.dart';
import '../../../../shared/dialogs/app_dialog.dart';
import '../../../../shared/widgets/app_scaffold.dart';
import '../../../../shared/widgets/app_text.dart';
import '../../../../shared/widgets/dashed_border_box.dart';
import '../../../../shared/widgets/page_header.dart';
import '../../domain/entities/accounting_connection.dart';
import '../../domain/entities/accounting_provider.dart';
import '../viewmodels/accounting_connect_view_model.dart';
import '../widgets/accounting_provider_card.dart';
import '../widgets/organisation_picker_sheet.dart';
import '../widgets/receipts_top_bar.dart';
import '../widgets/upload_notice_banner.dart';

class ChooseAccountingSoftwareScreen extends StatefulWidget {
  const ChooseAccountingSoftwareScreen({super.key});

  @override
  State<ChooseAccountingSoftwareScreen> createState() =>
      _ChooseAccountingSoftwareScreenState();
}

class _ChooseAccountingSoftwareScreenState
    extends State<ChooseAccountingSoftwareScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _entrance;
  late final Animation<double> _fade;
  late final Animation<Offset> _slide;
  late final TapGestureRecognizer _settingsRecognizer;

  @override
  void initState() {
    super.initState();
    _entrance = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 480),
    );
    _fade = CurvedAnimation(parent: _entrance, curve: Curves.easeOut);
    _slide = Tween<Offset>(
      begin: const Offset(0, 0.04),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _entrance, curve: Curves.easeOutCubic));
    _settingsRecognizer = TapGestureRecognizer()
      ..onTap = () {
        context.showSnack('Settings — coming soon');
      };
    _entrance.forward();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkWorkspace());
  }

  /// Already connected (e.g. on another device): skip straight to receipts.
  Future<void> _checkWorkspace() async {
    if (!mounted) return;
    final connected = await context.read<AccountingConnectViewModel>().init();
    if (connected && mounted) context.go(AppRoutes.receipts);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _settingsRecognizer.dispose();
    _entrance.dispose();
    super.dispose();
  }

  /// Back from Xero / QuickBooks consent in the browser.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    final vm = context.read<AccountingConnectViewModel>();
    if (!vm.isAwaitingAuthorization) return;
    vm.confirmAuthorization().then((connected) {
      if (connected && mounted) _finishConnected();
    });
  }

  Future<void> _connect(AccountingProvider provider) async {
    final vm = context.read<AccountingConnectViewModel>();
    var processBacklog = false;
    if (provider.system == AccountingSystem.xero) {
      final choice = await showAppDialog<bool>(
        context: context,
        title: 'Process existing receipts after connect?',
        message: 'Choose how previously extracted receipts should be handled '
            'right after you connect.',
        primaryLabel: 'Yes, connect and process',
        secondaryLabel: 'Connect without backlog',
      );
      if (choice == null || !mounted) return;
      processBacklog = choice;
    }
    await _handle(
      await vm.connect(provider.system, processBacklog: processBacklog),
    );
  }

  Future<void> _handle(Result<AccountingConnectResult> result) async {
    if (!mounted) return;
    switch (result) {
      case Error(:final failure)
          when failure.code == ApiErrorCodes.noOrganisation:
        await _offerToCreateOrganisation();
      case Error(:final failure) when _needsUpgrade(failure):
        await _offerUpgrade(failure);
      case Error(:final failure):
        context.showSnack(failure.message, isError: true);
      case Success(data: AuthorizeInBrowser(:final url)):
        await ExternalLinks.open(context, url);
      case Success(data: AccountingConnected()):
        _finishConnected();
      case Success(data: ChooseOrganisation(:final organisations)):
        final picked = await showOrganisationPicker(context, organisations);
        if (picked == null || !mounted) return;
        final vm = context.read<AccountingConnectViewModel>();
        await _handle(await vm.linkOrganisation(picked.id));
    }
  }

  /// FinanceBee Accounts is gated on the `accounting` entitlement; its
  /// rejection arrives as plain text rather than `entitlement_required`.
  static bool _needsUpgrade(Failure failure) {
    if (failure is EntitlementFailure) return true;
    final text = failure.message.toLowerCase();
    return text.contains('subscription') &&
        (text.contains('does not include') || text.contains('renew'));
  }

  Future<void> _offerUpgrade(Failure failure) async {
    final upgradeUrl = failure is EntitlementFailure ? failure.upgradeUrl : null;
    final pricingUrl = context.read<AppEnvironment>().pricingUrl;
    final open = await showAppDialog<bool>(
      context: context,
      title: 'Upgrade to use FinanceBee Accounts',
      message: '${failure.message}\n\nChoose a plan that includes accounting, '
          'then come back and connect again.',
      primaryLabel: 'View plans',
      secondaryLabel: 'Not now',
    );
    if (open == true && mounted) {
      await ExternalLinks.open(context, upgradeUrl ?? pricingUrl);
    }
  }

  Future<void> _offerToCreateOrganisation() async {
    final open = await showAppDialog<bool>(
      context: context,
      title: 'No FinanceBee Accounts organisation yet',
      message: 'Create your organisation in FinanceBee Accounts using this same '
          'login, then come back here and tap Connect FinanceBee Accounts again.',
      primaryLabel: 'Open FinanceBee Accounts',
      secondaryLabel: 'Not now',
    );
    if (open == true && mounted) {
      await ExternalLinks.open(context, ExternalLinks.financeBeeAccounts);
    }
  }

  void _finishConnected() {
    context.showSnack('Accounting software connected');
    context.go(AppRoutes.receipts);
  }

  List<AccountingProvider> _providers(AccountingConnectViewModel vm) => [
        for (final provider in _allProviders)
          vm.isAvailable(provider.system)
              ? provider
              : AccountingProvider(
                  system: provider.system,
                  name: provider.name,
                  description: provider.description,
                  features: provider.features,
                  buttonLabel: 'Coming soon',
                  badgeLabel: 'COMING SOON',
                  badgeKind: ProviderBadgeKind.comingSoon,
                  buttonStyle: ProviderButtonStyle.muted,
                  logoColor: provider.logoColor,
                  logo: provider.logo,
                ),
      ];

  List<AccountingProvider> get _allProviders => [
        AccountingProvider(
          system: AccountingSystem.xero,
          name: 'Xero',
          description:
              'Push receipts as draft ACCPAY bills with attachments.',
          features: const [
            'Draft supplier bills',
            'Receipt attachments',
          ],
          buttonLabel: 'Connect Xero',
          badgeLabel: 'RECOMMENDED',
          badgeKind: ProviderBadgeKind.recommended,
          buttonStyle: ProviderButtonStyle.primary,
          logoColor: AppColors.xero,
          highlighted: true,
          logo: const _XeroMark(),
        ),
        AccountingProvider(
          system: AccountingSystem.quickBooks,
          name: 'QuickBooks Online',
          description: 'Push receipts as bills in QuickBooks Online.',
          features: const [
            'Supplier bills',
            'Chart of accounts',
          ],
          buttonLabel: 'Connect QuickBooks',
          badgeLabel: 'AVAILABLE',
          badgeKind: ProviderBadgeKind.available,
          buttonStyle: ProviderButtonStyle.outlined,
          logoColor: AppColors.quickBooks,
          logo: const _QuickBooksMark(),
        ),
        AccountingProvider(
          system: AccountingSystem.financeBeeAccounts,
          name: 'FinanceBee Accounts',
          description: 'Push receipts as draft bills. No extra login.',
          features: const [
            'Draft bills',
            'Uses your FinanceBee login',
          ],
          buttonLabel: 'Connect FinanceBee Accounts',
          badgeLabel: 'BUILT-IN',
          badgeKind: ProviderBadgeKind.builtIn,
          buttonStyle: ProviderButtonStyle.outlined,
          logoColor: AppColors.surface,
          logo: const BrandLogo(size: 33),
        ),
      ];

  @override
  Widget build(BuildContext context) {
    final horizontal = Responsive.value<double>(
      context,
      phone: 20,
      tablet: 32,
      desktop: 40,
    );
    final connect = context.watch<AccountingConnectViewModel>();
    final providers = _providers(connect);
    final checkError = connect.checkError;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: Colors.transparent,
      ),
      child: AppScaffold(
        backgroundColor: AppColors.background,
        body: FadeTransition(
          opacity: _fade,
          child: SlideTransition(
            position: _slide,
            child: CustomScrollView(
              physics: const BouncingScrollPhysics(),
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(horizontal, 6, horizontal, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const ReceiptsTopBar(),
                        const SizedBox(height: 18),
                        _Header(checking: connect.isChecking),
                        const SizedBox(height: 18),
                        _UploadCta(
                          onPressed: () => context.go(AppRoutes.receipts),
                        ),
                        const SizedBox(height: 20),
                        if (checkError != null && !connect.isChecking) ...[
                          UploadNoticeBanner(
                            tone: NoticeTone.error,
                            title: 'Could not check accounting status',
                            message: checkError,
                            actionLabel: 'Try again',
                            onAction: _checkWorkspace,
                          ),
                          const SizedBox(height: 14),
                        ],
                      ],
                    ),
                  ),
                ),
                SliverPadding(
                  padding: EdgeInsets.symmetric(horizontal: horizontal),
                  sliver: SliverToBoxAdapter(
                    child: connect.isChecking
                        ? _ProviderSkeletons(count: providers.length)
                        : _ProviderLayout(
                            providers: providers,
                            busySystem: connect.busySystem,
                            onConnect: _connect,
                          ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      horizontal,
                      18,
                      horizontal,
                      MediaQuery.paddingOf(context).bottom + 44,
                    ),
                    child: _FooterNote(settingsRecognizer: _settingsRecognizer),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.checking});

  final bool checking;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 620),
      child: PageHeader(
        eyebrow: 'Accounting',
        title: checking
            ? 'Checking your account…'
            : 'Choose your accounting software',
        titleSize: Responsive.value<double>(
          context,
          phone: 27,
          tablet: 30,
          desktop: 32,
        ),
        subtitle: 'Reviewed receipts are pushed as draft supplier bills. '
            'Pick one provider for this workspace.',
      ),
    );
  }
}

class _ProviderSkeletons extends StatelessWidget {
  const _ProviderSkeletons({required this.count});

  final int count;

  static const double _height = 236;

  @override
  Widget build(BuildContext context) {
    Widget bar(double width, double height) => Container(
          width: width,
          height: height,
          decoration: BoxDecoration(
            color: AppColors.surfaceMuted,
            borderRadius: BorderRadius.circular(AppRadius.sm),
          ),
        );
    final card = Container(
      height: _height,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.card,
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              bar(46, 46),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [bar(120, 14), const SizedBox(height: 8), bar(70, 12)],
              ),
            ],
          ),
          const SizedBox(height: 16),
          bar(double.infinity, 12),
          const SizedBox(height: 8),
          bar(180, 12),
          const Spacer(),
          bar(double.infinity, 46),
        ],
      ),
    );
    return Semantics(
      label: 'Checking your account',
      child: Column(
        children: [
          for (var i = 0; i < count; i++) ...[
            card,
            if (i != count - 1) const SizedBox(height: 14),
          ],
        ],
      ),
    );
  }
}

class _ProviderLayout extends StatelessWidget {
  const _ProviderLayout({
    required this.providers,
    required this.busySystem,
    required this.onConnect,
  });

  final List<AccountingProvider> providers;
  final AccountingSystem? busySystem;
  final ValueChanged<AccountingProvider> onConnect;

  Widget _card(AccountingProvider provider) {
    return AccountingProviderCard(
      provider: provider,
      isLoading: busySystem == provider.system,
      onConnect: busySystem == null &&
              provider.badgeKind != ProviderBadgeKind.comingSoon
          ? () => onConnect(provider)
          : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isPhone = Responsive.isPhone(context);

    if (isPhone) {
      return Column(
        children: [
          for (var i = 0; i < providers.length; i++) ...[
            _card(providers[i]),
            if (i != providers.length - 1) const SizedBox(height: 14),
          ],
        ],
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = 14.0;
        const minCardWidth = 280.0;
        final columns = ((constraints.maxWidth + gap) / (minCardWidth + gap))
            .floor()
            .clamp(1, 3);
        final cardWidth =
            (constraints.maxWidth - gap * (columns - 1)) / columns;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final provider in providers)
              SizedBox(width: cardWidth, child: _card(provider)),
          ],
        );
      },
    );
  }
}

class _FooterNote extends StatelessWidget {
  const _FooterNote({required this.settingsRecognizer});

  final TapGestureRecognizer settingsRecognizer;

  @override
  Widget build(BuildContext context) {
    final base = AppTypography.caption.copyWith(
      color: AppColors.textSecondary,
      height: 1.5,
      fontSize: 13,
    );
    final link = base.copyWith(
      color: AppColors.accent,
      fontWeight: FontWeight.w600,
    );

    return DashedBorderBox(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 2),
            child: Icon(
              Icons.info_outline_rounded,
              size: 16,
              color: AppColors.textTertiary,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text.rich(
              TextSpan(
                style: base,
                children: [
                  const TextSpan(text: 'You can change provider later from '),
                  TextSpan(
                    text: 'Settings',
                    style: link,
                    recognizer: settingsRecognizer,
                  ),
                  const TextSpan(
                    text: ' by disconnecting and returning here.',
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _XeroMark extends StatelessWidget {
  const _XeroMark();

  @override
  Widget build(BuildContext context) {
    return const AppText(
      'X',
      variant: AppTextVariant.title,
      color: Colors.white,
      fontWeight: FontWeight.w800,
      fontSize: 17,
    );
  }
}

class _QuickBooksMark extends StatelessWidget {
  const _QuickBooksMark();

  @override
  Widget build(BuildContext context) {
    return const AppText(
      'qb',
      variant: AppTextVariant.label,
      color: Colors.white,
      fontWeight: FontWeight.w800,
      fontSize: 16,
      letterSpacing: -0.32,
    );
  }
}

class _UploadCta extends StatelessWidget {
  const _UploadCta({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.accentSoft,
      shape: const RoundedRectangleBorder(
        borderRadius: AppRadius.card,
        side: BorderSide(color: AppColors.accentBorder),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onPressed,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.accent,
                  borderRadius: AppRadius.container,
                ),
                child: const Icon(
                  Icons.cloud_upload_rounded,
                  color: Colors.white,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppText(
                      'Upload receipts',
                      variant: AppTextVariant.label,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                    SizedBox(height: 2),
                    AppText(
                      'No connection needed. Scan now, push to your ledger later.',
                      variant: AppTextVariant.caption,
                      color: AppColors.textSecondary,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(
                Icons.arrow_forward_rounded,
                color: AppColors.accent,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
