import 'package:flutter/material.dart';

import '../../../../core/colors/app_colors.dart';
import '../../../../core/dimensions/app_radius.dart';
import '../../../../shared/loaders/loading_indicator.dart';
import '../../../../shared/widgets/app_text.dart';
import '../../domain/entities/accounting_provider.dart';

class AccountingProviderCard extends StatelessWidget {
  const AccountingProviderCard({
    super.key,
    required this.provider,
    this.onConnect,
    this.isLoading = false,
  });

  final AccountingProvider provider;

  /// Null disables the button.
  final VoidCallback? onConnect;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final featured = provider.highlighted;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.card,
        border: Border.all(
          color: featured ? AppColors.accent : AppColors.border,
          width: featured ? 1.5 : 1,
        ),
        boxShadow: featured
            ? [
                BoxShadow(
                  color: AppColors.accent.withValues(alpha: 0.14),
                  blurRadius: 26,
                  offset: const Offset(0, 10),
                ),
              ]
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _ProviderLogo(color: provider.logoColor, child: provider.logo),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppText(
                      provider.name,
                      variant: AppTextVariant.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 3),
                    _ProviderBadge(
                      label: provider.badgeLabel,
                      kind: provider.badgeKind,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          AppText(
            provider.description,
            variant: AppTextVariant.bodySecondary,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
          ),
          if (provider.features.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final feature in provider.features)
                  _FeatureChip(label: feature),
              ],
            ),
          ],
          const SizedBox(height: 16),
          _ConnectButton(
            label: provider.buttonLabel,
            style: provider.buttonStyle,
            onPressed: onConnect,
            isLoading: isLoading,
          ),
        ],
      ),
    );
  }
}

class _ProviderLogo extends StatelessWidget {
  const _ProviderLogo({required this.color, required this.child});

  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final isWhite = color == AppColors.surface;
    return Container(
      width: 46,
      height: 46,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: isWhite ? Border.all(color: AppColors.border) : null,
      ),
      child: child,
    );
  }
}

class _ProviderBadge extends StatelessWidget {
  const _ProviderBadge({required this.label, required this.kind});

  final String label;
  final ProviderBadgeKind kind;

  @override
  Widget build(BuildContext context) {
    final (Color bg, Color fg, Color? border) = switch (kind) {
      ProviderBadgeKind.recommended => (AppColors.accent, Colors.white, null),
      ProviderBadgeKind.available => (
          AppColors.successSurface,
          AppColors.success,
          AppColors.successBorder,
        ),
      ProviderBadgeKind.builtIn => (
          AppColors.primaryMuted,
          AppColors.builtInInk,
          AppColors.featureOrangeBorder,
        ),
      ProviderBadgeKind.comingSoon => (
          AppColors.surfaceMuted,
          AppColors.textTertiary,
          AppColors.border,
        ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: border == null ? null : Border.all(color: border),
      ),
      child: AppText(
        label.toUpperCase(),
        variant: AppTextVariant.caption,
        color: fg,
        fontWeight: FontWeight.w700,
        fontSize: 10.5,
        letterSpacing: 0.84,
        height: 1.3,
      ),
    );
  }
}

class _FeatureChip extends StatelessWidget {
  const _FeatureChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(7, 5, 10, 5),
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.check_rounded, size: 14, color: AppColors.success),
          const SizedBox(width: 6),
          Flexible(
            child: AppText(
              label,
              variant: AppTextVariant.label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

class _ConnectButton extends StatelessWidget {
  const _ConnectButton({
    required this.label,
    required this.style,
    this.onPressed,
    this.isLoading = false,
  });

  final String label;
  final ProviderButtonStyle style;
  final VoidCallback? onPressed;
  final bool isLoading;

  static const _radius = BorderRadius.all(Radius.circular(10));

  @override
  Widget build(BuildContext context) {
    final (Color bg, Color fg, Color border) = switch (style) {
      ProviderButtonStyle.primary => (
          AppColors.accent,
          Colors.white,
          AppColors.accent,
        ),
      ProviderButtonStyle.muted => (
          AppColors.surfaceMuted,
          AppColors.textTertiary,
          AppColors.border,
        ),
      ProviderButtonStyle.outlined => (
          AppColors.surface,
          AppColors.textPrimary,
          AppColors.borderStrong,
        ),
    };

    final enabled = onPressed != null && !isLoading;
    final elevated = style == ProviderButtonStyle.primary && enabled;

    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      excludeSemantics: true,
      child: Opacity(
        opacity: onPressed == null && !isLoading ? 0.6 : 1,
        child: Container(
          width: double.infinity,
          height: 46,
          decoration: BoxDecoration(
            borderRadius: _radius,
            boxShadow: elevated
                ? [
                    BoxShadow(
                      color: AppColors.accent.withValues(alpha: 0.28),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ]
                : null,
          ),
          child: Material(
            color: bg,
            shape: RoundedRectangleBorder(
              borderRadius: _radius,
              side: BorderSide(color: border),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: enabled ? onPressed : null,
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: isLoading
                      ? LoadingIndicator(size: 18, color: fg, strokeWidth: 2.2)
                      : AppText(
                          label,
                          variant: AppTextVariant.button,
                          color: fg,
                          fontSize: 15,
                          fontWeight: style == ProviderButtonStyle.primary
                              ? FontWeight.w700
                              : FontWeight.w600,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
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
