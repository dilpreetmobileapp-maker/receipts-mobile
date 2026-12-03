import 'package:flutter/material.dart';

import '../../../../core/colors/app_colors.dart';
import '../../../../core/dimensions/app_radius.dart';
import '../../../../core/dimensions/app_sizes.dart';
import '../../../../core/dimensions/app_spacing.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../shared/spacing/gaps.dart';
import '../../../../shared/widgets/app_text.dart';
import '../services/receipt_file_picker.dart';

/// Camera / gallery / files entry points. Camera is the hero on phones.
class UploadSourcePanel extends StatelessWidget {
  const UploadSourcePanel({
    super.key,
    required this.enabled,
    required this.onSelected,
  });

  final bool enabled;
  final ValueChanged<ReceiptSource> onSelected;

  @override
  Widget build(BuildContext context) {
    final camera = _SourceTile(
      icon: Icons.photo_camera_rounded,
      title: 'Take a photo',
      subtitle: 'Snap a paper receipt',
      highlighted: true,
      enabled: enabled,
      onTap: () => onSelected(ReceiptSource.camera),
    );
    final gallery = _SourceTile(
      icon: Icons.photo_library_rounded,
      title: 'Gallery',
      subtitle: 'Pick saved photos',
      enabled: enabled,
      onTap: () => onSelected(ReceiptSource.gallery),
    );
    final files = _SourceTile(
      icon: Icons.upload_file_rounded,
      title: 'Files',
      subtitle: 'PDF or image',
      enabled: enabled,
      onTap: () => onSelected(ReceiptSource.files),
    );

    if (Responsive.isPhone(context)) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          camera,
          const VGap.sm(),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: gallery),
                const HGap.sm(),
                Expanded(child: files),
              ],
            ),
          ),
        ],
      );
    }

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: camera),
          const HGap.md(),
          Expanded(child: gallery),
          const HGap.md(),
          Expanded(child: files),
        ],
      ),
    );
  }
}

class _SourceTile extends StatelessWidget {
  const _SourceTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.enabled,
    required this.onTap,
    this.highlighted = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool enabled;
  final bool highlighted;
  final VoidCallback onTap;

  static const double _iconBoxSize = 44;

  @override
  Widget build(BuildContext context) {
    final background = highlighted ? Colors.transparent : AppColors.surface;
    final foreground = highlighted ? Colors.white : AppColors.textPrimary;
    final secondary =
        highlighted ? AppColors.onChromeMuted : AppColors.textSecondary;
    final iconBackground =
        highlighted ? AppColors.primary : AppColors.accentSoft;
    final iconColor = highlighted ? AppColors.navy : AppColors.accent;

    return Semantics(
      button: true,
      enabled: enabled,
      label: '$title. $subtitle',
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 200),
        opacity: enabled ? 1 : 0.5,
        child: Material(
          color: background,
          borderRadius: AppRadius.card,
          child: InkWell(
            borderRadius: AppRadius.card,
            onTap: enabled ? onTap : null,
            child: Ink(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                gradient: highlighted ? AppColors.chrome : null,
                borderRadius: AppRadius.card,
                border: highlighted
                    ? null
                    : Border.all(color: AppColors.border),
                boxShadow: highlighted
                    ? [
                        BoxShadow(
                          color: AppColors.navyDeep.withValues(alpha: 0.24),
                          blurRadius: 22,
                          offset: const Offset(0, 10),
                        ),
                      ]
                    : null,
              ),
              child: highlighted && Responsive.isPhone(context)
                  ? Row(
                      children: [
                        _iconBox(iconBackground, iconColor),
                        const HGap.md(),
                        Expanded(child: _labels(foreground, secondary)),
                        Icon(
                          Icons.arrow_forward_rounded,
                          color: foreground,
                          size: AppSizes.iconMd,
                        ),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _iconBox(iconBackground, iconColor),
                        const VGap.sm(),
                        _labels(foreground, secondary),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _iconBox(Color background, Color color) {
    return Container(
      width: _iconBoxSize,
      height: _iconBoxSize,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: background,
        borderRadius: AppRadius.container,
      ),
      child: Icon(icon, color: color, size: AppSizes.iconLg),
    );
  }

  Widget _labels(Color foreground, Color secondary) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        AppText(
          title,
          variant: AppTextVariant.label,
          fontSize: 15,
          fontWeight: FontWeight.w700,
          color: foreground,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const VGap.xxs(),
        AppText(
          subtitle,
          variant: AppTextVariant.caption,
          color: secondary,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }
}
