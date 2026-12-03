import 'package:flutter/material.dart';

import '../../../../core/colors/app_colors.dart';
import '../../../../core/dimensions/app_radius.dart';
import '../../../../shared/brand/concentric_rings.dart';
import '../../../../shared/widgets/app_text.dart';
import '../../domain/entities/feature_module.dart';

/// Navy workspace app card with favourite toggle, live status and Launch.
class FeatureCard extends StatelessWidget {
  const FeatureCard({
    super.key,
    required this.module,
    this.width,
    this.onLaunch,
    this.onFavoriteToggle,
  });

  final FeatureModule module;
  final double? width;
  final VoidCallback? onLaunch;
  final VoidCallback? onFavoriteToggle;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width ?? double.infinity,
      decoration: BoxDecoration(
        gradient: AppColors.chrome,
        borderRadius: AppRadius.featureCard,
        boxShadow: [
          BoxShadow(
            color: AppColors.navyDeep.withValues(alpha: 0.28),
            blurRadius: 32,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: AppRadius.featureCard,
        child: Stack(
          children: [
            const Positioned(
              right: -70 - 36,
              bottom: -90 - 36,
              child: ConcentricRings(
                diameter: 220,
                borderOpacity: 0.1,
                bands: [(36, 0.03)],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _AppIcon(color: module.accentColor),
                      const Spacer(),
                      _FavoriteButton(
                        isFavorite: module.isFavorite,
                        onPressed: onFavoriteToggle,
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  AppText(
                    module.title,
                    variant: AppTextVariant.heading,
                    color: Colors.white,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  AppText(
                    module.description,
                    variant: AppTextVariant.bodySecondary,
                    color: AppColors.onChromeMuted,
                  ),
                  const SizedBox(height: 22),
                  Row(
                    children: [
                      Expanded(
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: _LivePill(isActive: module.isActive),
                        ),
                      ),
                      const SizedBox(width: 12),
                      _LaunchButton(onPressed: onLaunch),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AppIcon extends StatelessWidget {
  const _AppIcon({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 52,
      height: 52,
      decoration: BoxDecoration(
        color: color,
        borderRadius: AppRadius.featureAvatar,
      ),
      child: const Icon(
        Icons.receipt_long_rounded,
        size: 26,
        color: AppColors.navy,
      ),
    );
  }
}

class _FavoriteButton extends StatelessWidget {
  const _FavoriteButton({required this.isFavorite, this.onPressed});

  final bool isFavorite;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      toggled: isFavorite,
      label: isFavorite ? 'Remove from favourites' : 'Add to favourites',
      excludeSemantics: true,
      child: Material(
        color: Colors.white.withValues(alpha: 0.1),
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.iconButton,
          side: BorderSide(color: Colors.white.withValues(alpha: 0.16)),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: SizedBox.square(
            dimension: 44,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 180),
              transitionBuilder: (child, animation) =>
                  ScaleTransition(scale: animation, child: child),
              child: Icon(
                isFavorite ? Icons.star_rounded : Icons.star_outline_rounded,
                key: ValueKey(isFavorite),
                size: 20,
                color: isFavorite ? AppColors.primary : const Color(0xFFDBE6F2),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LivePill extends StatelessWidget {
  const _LivePill({required this.isActive});

  final bool isActive;

  @override
  Widget build(BuildContext context) {
    final dot = isActive ? const Color(0xFF5FD39A) : AppColors.onChromeSubtle;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: isActive
            ? AppColors.statusActive.withValues(alpha: 0.35)
            : Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(
          color: isActive
              ? const Color(0xFFA0D6B8).withValues(alpha: 0.35)
              : Colors.white.withValues(alpha: 0.16),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
          ),
          const SizedBox(width: 7),
          Flexible(
            child: AppText(
              isActive ? 'Active' : 'Inactive',
              variant: AppTextVariant.label,
              color: isActive ? const Color(0xFFBFE3CF) : AppColors.onChromeMuted,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

class _LaunchButton extends StatelessWidget {
  const _LaunchButton({this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.primary,
      borderRadius: AppRadius.launchButton,
      child: InkWell(
        onTap: onPressed,
        borderRadius: AppRadius.launchButton,
        child: const SizedBox(
          height: 46,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 18),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                AppText(
                  'Launch',
                  variant: AppTextVariant.button,
                  fontSize: 15,
                  color: AppColors.navy,
                ),
                SizedBox(width: 8),
                Icon(Icons.arrow_forward_rounded, size: 17, color: AppColors.navy),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
