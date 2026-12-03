import 'package:flutter/material.dart';

import '../../../../core/colors/app_colors.dart';
import '../../../../core/dimensions/app_radius.dart';
import '../../../../core/dimensions/app_spacing.dart';
import '../../../../shared/widgets/app_text.dart';
import '../viewmodels/workspace_controller.dart';

/// Compact control showing the current company; opens the picker when tapped.
class WorkspaceSelectorChip extends StatelessWidget {
  const WorkspaceSelectorChip({
    super.key,
    required this.controller,
    required this.onTap,
  });

  final WorkspaceController controller;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final phase = controller.phase;
    if (phase == WorkspacePhase.unsupported ||
        phase == WorkspacePhase.loading) {
      return const SizedBox.shrink();
    }

    final label = switch (phase) {
      WorkspacePhase.ready => controller.selected?.name ?? 'Company',
      WorkspacePhase.needsSelection => 'Choose company',
      WorkspacePhase.empty => 'No companies',
      WorkspacePhase.error => 'Company unavailable',
      _ => 'Company',
    };
    final canTap = phase == WorkspacePhase.ready ||
        phase == WorkspacePhase.needsSelection ||
        phase == WorkspacePhase.error;

    return Material(
      color: AppColors.surfaceMuted,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: InkWell(
        onTap: canTap ? onTap : null,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: AppSpacing.xs,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.apartment_rounded,
                size: 16,
                color: phase == WorkspacePhase.needsSelection
                    ? AppColors.accent
                    : AppColors.textSecondary,
              ),
              const SizedBox(width: 6),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 140),
                child: AppText(
                  label,
                  variant: AppTextVariant.caption,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (canTap) ...[
                const SizedBox(width: 2),
                const Icon(
                  Icons.expand_more_rounded,
                  size: 18,
                  color: AppColors.textSecondary,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
