import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/colors/app_colors.dart';
import '../../../../core/dimensions/app_radius.dart';
import '../../../../core/utils/extensions/context_extensions.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../shared/brand/brand_mark.dart';
import '../../../../shared/brand/concentric_rings.dart';
import '../../../../shared/widgets/app_text.dart';

/// Navy hero with brand + heading, and a white sheet overlapping it that
/// holds the auth form. Scrolls as one unit so small phones and the
/// keyboard never clip content.
class AuthShell extends StatelessWidget {
  const AuthShell({
    super.key,
    required this.title,
    required this.subtitle,
    required this.child,
    this.heroBottomPadding = 72,
  });

  final String title;
  final String subtitle;
  final Widget child;
  final double heroBottomPadding;

  static const double _overlap = 40;
  static const double _contentMaxWidth = 460;

  @override
  Widget build(BuildContext context) {
    final horizontal = Responsive.value<double>(
      context,
      phone: 22,
      tablet: 32,
    );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: AppColors.surface,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: AppColors.surface,
        body: GestureDetector(
          onTap: context.hideKeyboard,
          behavior: HitTestBehavior.opaque,
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            physics: const ClampingScrollPhysics(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _Hero(
                  title: title,
                  subtitle: subtitle,
                  horizontal: horizontal,
                  bottomPadding: heroBottomPadding,
                  maxWidth: _contentMaxWidth,
                ),
                // Translating keeps the overlap without negative margins; the
                // freed space below the sheet doubles as bottom breathing room.
                Transform.translate(
                  offset: const Offset(0, -_overlap),
                  child: Container(
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: AppRadius.sheet,
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF001428).withValues(alpha: 0.12),
                          blurRadius: 30,
                          offset: const Offset(0, -10),
                        ),
                      ],
                    ),
                    padding: EdgeInsets.fromLTRB(
                      horizontal,
                      22,
                      horizontal,
                      MediaQuery.paddingOf(context).bottom,
                    ),
                    alignment: Alignment.topCenter,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        maxWidth: _contentMaxWidth,
                      ),
                      child: child,
                    ),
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

class _Hero extends StatelessWidget {
  const _Hero({
    required this.title,
    required this.subtitle,
    required this.horizontal,
    required this.bottomPadding,
    required this.maxWidth,
  });

  final String title;
  final String subtitle;
  final double horizontal;
  final double bottomPadding;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.paddingOf(context).top;
    final titleSize = Responsive.value<double>(context, phone: 30, tablet: 34);
    final logoWidth = (MediaQuery.sizeOf(context).width * 0.5).clamp(168.0, 260.0);
    const rings = ConcentricRings(diameter: 260);

    return ClipRect(
      child: DecoratedBox(
        decoration: const BoxDecoration(gradient: AppColors.chrome),
        child: Stack(
          children: [
            Positioned(
              right: -90 - 92,
              top: -60 - 92,
              child: rings,
            ),
            Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: maxWidth + horizontal * 2),
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    horizontal + 2,
                    topInset + 14,
                    horizontal + 2,
                    bottomPadding,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Align(
                        alignment: Alignment.centerLeft,
                        child: BrandLockup(maxWidth: logoWidth, onDark: true),
                      ),
                      const SizedBox(height: 22),
                      AppText(
                        title,
                        variant: AppTextVariant.display,
                        color: Colors.white,
                        fontSize: titleSize,
                        letterSpacing: -0.03 * titleSize,
                      ),
                      const SizedBox(height: 8),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 320),
                        child: AppText(
                          subtitle,
                          variant: AppTextVariant.body,
                          color: AppColors.onChromeMuted,
                          height: 1.45,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
