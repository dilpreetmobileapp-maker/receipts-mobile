import 'package:flutter/material.dart';

import '../../core/colors/app_colors.dart';
import '../../core/dimensions/app_sizes.dart';
import '../../core/utils/responsive.dart';
import 'responsive_layout.dart';

class AppScaffold extends StatelessWidget {
  const AppScaffold({
    super.key,
    required this.body,
    this.appBar,
    this.floatingActionButton,
    this.bottomNavigationBar,
    this.backgroundColor,
    this.resizeToAvoidBottomInset = true,
    this.extendBodyBehindAppBar = false,
    this.safeArea = true,
    this.safeAreaBottom = true,
    this.padding,
    this.centerContent = false,
    this.maxContentWidth,
    this.bottomSheet,
  });

  final Widget body;
  final PreferredSizeWidget? appBar;
  final Widget? floatingActionButton;
  final Widget? bottomNavigationBar;
  final Color? backgroundColor;
  final bool resizeToAvoidBottomInset;
  final bool extendBodyBehindAppBar;
  final bool safeArea;
  final bool safeAreaBottom;
  final EdgeInsetsGeometry? padding;
  final bool centerContent;
  final double? maxContentWidth;
  final Widget? bottomSheet;

  @override
  Widget build(BuildContext context) {
    Widget content = body;

    if (padding != null) {
      content = Padding(padding: padding!, child: content);
    }

    if (centerContent) {
      content = ResponsiveLayout(
        maxWidth: maxContentWidth ??
            Responsive.value(
              context,
              phone: AppSizes.maxContentWidth,
              tablet: AppSizes.maxTabletContentWidth,
              desktop: AppSizes.maxTabletContentWidth,
            ),
        child: content,
      );
    }

    if (safeArea) {
      content = SafeArea(
        bottom: safeAreaBottom,
        child: content,
      );
    }

    return Scaffold(
      appBar: appBar,
      backgroundColor: backgroundColor ?? AppColors.background,
      resizeToAvoidBottomInset: resizeToAvoidBottomInset,
      extendBodyBehindAppBar: extendBodyBehindAppBar,
      floatingActionButton: floatingActionButton,
      bottomNavigationBar: bottomNavigationBar,
      bottomSheet: bottomSheet,
      body: content,
    );
  }
}
