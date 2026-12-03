import 'package:flutter/material.dart';

import '../../core/colors/app_colors.dart';
import '../../core/typography/app_typography.dart';

/// "Finance" + bee-yellow "Bee" wordmark.
class Wordmark extends StatelessWidget {
  const Wordmark({
    super.key,
    this.fontSize = 16,
    this.onDark = true,
    this.fontWeight = FontWeight.w800,
  });

  final double fontSize;
  final bool onDark;
  final FontWeight fontWeight;

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(
        text: 'Finance',
        children: const [
          TextSpan(
            text: 'Bee',
            style: TextStyle(color: AppColors.wordmarkBee),
          ),
        ],
      ),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        fontFamily: AppTypography.fontFamily,
        fontSize: fontSize,
        fontWeight: fontWeight,
        letterSpacing: -0.02 * fontSize,
        height: 1.15,
        color: onDark ? Colors.white : AppColors.wordmarkInk,
      ),
    );
  }
}
