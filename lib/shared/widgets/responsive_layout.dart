import 'package:flutter/material.dart';

import '../../core/dimensions/app_spacing.dart';
import '../../core/utils/responsive.dart';

/// Constrains content width and centers it on larger screens.
class ResponsiveLayout extends StatelessWidget {
  const ResponsiveLayout({
    super.key,
    required this.child,
    this.maxWidth,
    this.padding,
    this.alignment = Alignment.topCenter,
  });

  final Widget child;
  final double? maxWidth;
  final EdgeInsetsGeometry? padding;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    final double resolvedMaxWidth = maxWidth ??
        Responsive.value<double>(
          context,
          phone: double.infinity,
          tablet: 520,
          desktop: 560,
        );

    return Align(
      alignment: alignment,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: resolvedMaxWidth),
        child: padding != null
            ? Padding(padding: padding!, child: child)
            : child,
      ),
    );
  }
}

/// Switches layouts by device type.
class ResponsiveBuilder extends StatelessWidget {
  const ResponsiveBuilder({
    super.key,
    required this.phone,
    this.tablet,
    this.desktop,
  });

  final WidgetBuilder phone;
  final WidgetBuilder? tablet;
  final WidgetBuilder? desktop;

  @override
  Widget build(BuildContext context) {
    return switch (Responsive.deviceType(context)) {
      DeviceType.desktop => (desktop ?? tablet ?? phone)(context),
      DeviceType.tablet => (tablet ?? phone)(context),
      DeviceType.phone => phone(context),
    };
  }
}

/// Horizontal page padding that adapts to screen size.
EdgeInsets responsivePagePadding(BuildContext context) {
  final horizontal = Responsive.value(
    context,
    phone: AppSpacing.lg,
    tablet: AppSpacing.xl,
    desktop: AppSpacing.xxl,
  );
  return EdgeInsets.symmetric(horizontal: horizontal);
}
