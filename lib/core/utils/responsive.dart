import 'package:flutter/material.dart';

/// Breakpoints for responsive layouts.
abstract final class Breakpoints {
  static const double mobile = 600;
  static const double tablet = 900;
  static const double desktop = 1200;
}

enum DeviceType { phone, tablet, desktop }

/// Reusable responsive helpers — prefer these over ad-hoc MediaQuery math.
abstract final class Responsive {
  static Size sizeOf(BuildContext context) => MediaQuery.sizeOf(context);

  static double widthOf(BuildContext context) => sizeOf(context).width;

  static double heightOf(BuildContext context) => sizeOf(context).height;

  static EdgeInsets paddingOf(BuildContext context) =>
      MediaQuery.paddingOf(context);

  static double textScaleOf(BuildContext context) =>
      MediaQuery.textScalerOf(context).scale(1);

  static bool isPhone(BuildContext context) =>
      widthOf(context) < Breakpoints.mobile;

  static bool isTablet(BuildContext context) {
    final width = widthOf(context);
    return width >= Breakpoints.mobile && width < Breakpoints.desktop;
  }

  static bool isDesktop(BuildContext context) =>
      widthOf(context) >= Breakpoints.desktop;

  static DeviceType deviceType(BuildContext context) {
    final width = widthOf(context);
    if (width >= Breakpoints.desktop) return DeviceType.desktop;
    if (width >= Breakpoints.mobile) return DeviceType.tablet;
    return DeviceType.phone;
  }

  /// Picks a value by breakpoint without scattering MediaQuery math.
  static T value<T>(
    BuildContext context, {
    required T phone,
    T? tablet,
    T? desktop,
  }) {
    switch (deviceType(context)) {
      case DeviceType.desktop:
        return desktop ?? tablet ?? phone;
      case DeviceType.tablet:
        return tablet ?? phone;
      case DeviceType.phone:
        return phone;
    }
  }

  static bool isLandscape(BuildContext context) =>
      MediaQuery.orientationOf(context) == Orientation.landscape;

  static bool isKeyboardVisible(BuildContext context) =>
      MediaQuery.viewInsetsOf(context).bottom > 0;
}
