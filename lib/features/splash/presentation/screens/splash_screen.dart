import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../../core/colors/app_colors.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../shared/brand/brand_mark.dart';
import '../../../../shared/brand/concentric_rings.dart';
import '../../../../shared/widgets/app_text.dart';
import '../../../authentication/presentation/session/session_controller.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late final AnimationController _intro;
  late final AnimationController _loader;
  late final Animation<double> _fade;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _intro = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _loader = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat();
    _fade = CurvedAnimation(parent: _intro, curve: Curves.easeOut);
    _scale = Tween<double>(begin: 0.92, end: 1).animate(
      CurvedAnimation(parent: _intro, curve: Curves.easeOutBack),
    );
    _intro.forward();
    _navigate();
    WidgetsBinding.instance.addPostFrameCallback((_) => _precacheLogo());
  }

  Future<void> _precacheLogo() async {
    if (!mounted) return;
    await precacheImage(const AssetImage(BrandLockup.assetOnDark), context);
    if (mounted) setState(() {});
  }

  Future<void> _navigate() async {
    final session = context.read<SessionController>();
    await Future.wait([
      Future<void>.delayed(AppConstants.splashDuration),
      session.restore(),
    ]);
    if (!mounted) return;
    context.go(session.isAuthenticated ? AppRoutes.home : AppRoutes.signIn);
  }

  @override
  void dispose() {
    _intro.dispose();
    _loader.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = Responsive.sizeOf(context);
    const side = 24.0;
    final logoWidth = (size.width - side * 2).clamp(240.0, 480.0);
    final ringSize = logoWidth * 1.15;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
      ),
      child: Scaffold(
        backgroundColor: AppColors.navyDeep,
        body: DecoratedBox(
          decoration: const BoxDecoration(gradient: AppColors.chrome),
          child: Stack(
            fit: StackFit.expand,
            children: [
              SafeArea(
                child: Column(
                  children: [
                    const Spacer(),
                    FadeTransition(
                      opacity: _fade,
                      child: ScaleTransition(
                        scale: _scale,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: side),
                          child: Center(
                            child: SizedBox(
                              width: logoWidth,
                              height: logoWidth / BrandLockup.aspectRatio,
                              child: Stack(
                                alignment: Alignment.center,
                                clipBehavior: Clip.none,
                                children: [
                                  OverflowBox(
                                    maxWidth: double.infinity,
                                    maxHeight: double.infinity,
                                    child: ConcentricRings(
                                      diameter: ringSize,
                                      borderOpacity: 0.08,
                                      bands: const [
                                        (60, 0.03),
                                        (130, 0.02),
                                        (210, 0.015),
                                      ],
                                    ),
                                  ),
                                  BrandLockup(
                                    maxWidth: logoWidth,
                                    onDark: true,
                                    alignment: Alignment.center,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const Spacer(),
                    _Loader(animation: _loader),
                    const SizedBox(height: 14),
                    const AppText(
                      'Connecting securely',
                      variant: AppTextVariant.caption,
                      fontSize: 12,
                      color: AppColors.onChromeSubtle,
                    ),
                    const SizedBox(height: 48),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Loader extends StatelessWidget {
  const _Loader({required this.animation});

  final Animation<double> animation;

  static const double _width = 120;
  static const double _bar = _width * 0.46;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(2),
      child: Container(
        width: _width,
        height: 4,
        color: Colors.white.withValues(alpha: 0.12),
        child: AnimatedBuilder(
          animation: animation,
          builder: (context, _) {
            final t = Curves.easeInOut.transform(animation.value);
            return Stack(
              children: [
                Positioned(
                  left: -_bar + (_width + _bar) * t,
                  top: 0,
                  bottom: 0,
                  width: _bar,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
