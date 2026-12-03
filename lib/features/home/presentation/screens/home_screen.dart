import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../../core/colors/app_colors.dart';
import '../../../../core/dimensions/app_radius.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../shared/brand/brand_mark.dart';
import '../../../../shared/buttons/square_icon_button.dart';
import '../../../../shared/widgets/app_text.dart';
import '../../../../shared/widgets/page_header.dart';
import '../../../authentication/presentation/session/session_controller.dart';
import '../../domain/entities/feature_module.dart';
import '../widgets/feature_card.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  late FeatureModule _receipts;
  late final AnimationController _entrance;
  late final Animation<double> _fade;
  late final Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();
    _receipts = _receiptsModule;
    _entrance = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    );
    _fade = CurvedAnimation(parent: _entrance, curve: Curves.easeOut);
    _slide = Tween<Offset>(
      begin: const Offset(0, 0.04),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _entrance, curve: Curves.easeOutCubic));
    _entrance.forward();
  }

  @override
  void dispose() {
    _entrance.dispose();
    super.dispose();
  }

  void _toggleFavorite() {
    setState(() {
      _receipts = _receipts.copyWith(isFavorite: !_receipts.isFavorite);
    });
  }

  @override
  Widget build(BuildContext context) {
    final horizontal = Responsive.value<double>(
      context,
      phone: 20,
      tablet: 32,
      desktop: 40,
    );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: Colors.transparent,
      ),
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          bottom: false,
          child: FadeTransition(
            opacity: _fade,
            child: SlideTransition(
              position: _slide,
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: EdgeInsets.fromLTRB(
                  horizontal,
                  8,
                  horizontal,
                  MediaQuery.paddingOf(context).bottom + 28,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 560),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const _HomeTopBar(),
                        const SizedBox(height: 18),
                        const _WorkspaceHeader(),
                        const SizedBox(height: 20),
                        FeatureCard(
                          module: _receipts,
                          onFavoriteToggle: _toggleFavorite,
                          onLaunch: () => context.go(AppRoutes.receiptsLaunch),
                        ),
                        const SizedBox(height: 16),
                        const _HowItWorks(),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _HomeTopBar extends StatelessWidget {
  const _HomeTopBar();

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionController>();
    final firstName = session.user?.firstName;

    final logoWidth =
        (MediaQuery.sizeOf(context).width * 0.46).clamp(156.0, 230.0);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppText(
                firstName == null || firstName.isEmpty
                    ? 'Welcome back'
                    : 'Welcome back, $firstName',
                variant: AppTextVariant.caption,
                fontSize: 13,
                fontWeight: FontWeight.w500,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 8),
              BrandLockup(maxWidth: logoWidth),
            ],
          ),
        ),
        const SizedBox(width: 12),
        SquareIconButton(
          icon: Icons.logout_rounded,
          semanticLabel: 'Sign out',
          tooltip: 'Sign out',
          isLoading: session.isSigningOut,
          onPressed: session.signOut,
        ),
      ],
    );
  }
}

class _WorkspaceHeader extends StatelessWidget {
  const _WorkspaceHeader();

  @override
  Widget build(BuildContext context) {
    final planName = context.select<SessionController, String?>(
      (s) => s.user?.planName,
    );

    return PageHeader(
      eyebrow: 'Your workspace',
      title: 'Ready when you are',
      subtitle: 'Open Receipts to scan and file expenses instantly.',
      eyebrowTrailing: planName == null || planName.isEmpty
          ? null
          : _PlanChip(label: planName),
    );
  }
}

class _PlanChip extends StatelessWidget {
  const _PlanChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 140),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.accentSoft,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: AppColors.accentBorder),
      ),
      child: AppText(
        label,
        variant: AppTextVariant.caption,
        fontSize: 11,
        fontWeight: FontWeight.w700,
        height: 1.3,
        color: AppColors.accentPressed,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}

class _HowItWorks extends StatelessWidget {
  const _HowItWorks();

  static const _steps = [
    ('Tap Launch to open Receipts', 'Your workspace opens signed in'),
    ('Snap or upload an invoice', 'It is sent to Receipt Sync for you'),
    ('Review and publish', 'Reviewed receipts go to your accounting'),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.card,
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 14, 16, 10),
            child: AppText('How it works', variant: AppTextVariant.eyebrow),
          ),
          for (var i = 0; i < _steps.length; i++)
            _StepRow(number: i + 1, title: _steps[i].$1, detail: _steps[i].$2),
        ],
      ),
    );
  }
}

class _StepRow extends StatelessWidget {
  const _StepRow({
    required this.number,
    required this.title,
    required this.detail,
  });

  final int number;
  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.divider)),
      ),
      child: Row(
        children: [
          Container(
            width: 28,
            height: 28,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.accentSoft,
              borderRadius: BorderRadius.circular(AppRadius.sm),
            ),
            child: AppText(
              '$number',
              variant: AppTextVariant.label,
              fontWeight: FontWeight.w700,
              color: AppColors.accentPressed,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText(
                  title,
                  variant: AppTextVariant.body,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  height: 1.35,
                ),
                const SizedBox(height: 1),
                AppText(detail, variant: AppTextVariant.caption),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

const FeatureModule _receiptsModule = FeatureModule(
  id: 'receipts',
  initials: 'RE',
  title: 'Receipts',
  description: 'Snap a receipt, it files itself',
  accentColor: AppColors.featureOrange,
  borderColor: AppColors.featureOrangeBorder,
);
