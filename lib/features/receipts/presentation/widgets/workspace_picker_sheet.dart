import 'package:flutter/material.dart';

import '../../../../core/colors/app_colors.dart';
import '../../../../core/dimensions/app_radius.dart';
import '../../../../core/dimensions/app_spacing.dart';
import '../../../../shared/spacing/gaps.dart';
import '../../../../shared/widgets/app_text.dart';
import '../../domain/entities/workspace.dart';

/// Lets the user pick which company to upload and review receipts for.
Future<Workspace?> showWorkspacePicker(
  BuildContext context, {
  required List<Workspace> workspaces,
  String? selectedPublicId,
  String title = 'Choose a company',
  String message =
      'Pick a company from your list. New companies are added on the website.',
}) {
  return showModalBottomSheet<Workspace>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
    ),
    builder: (context) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            0,
            AppSpacing.lg,
            AppSpacing.lg,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppText(
                title,
                variant: AppTextVariant.title,
                fontWeight: FontWeight.w800,
              ),
              const VGap.xs(),
              AppText(message, variant: AppTextVariant.bodySecondary),
              const VGap.md(),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: workspaces.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final workspace = workspaces[index];
                    final selected = workspace.publicId == selectedPublicId;
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(
                        selected
                            ? Icons.business_center_rounded
                            : Icons.apartment_rounded,
                        color: selected ? AppColors.accent : AppColors.navy,
                      ),
                      title: AppText(
                        workspace.name,
                        variant: AppTextVariant.label,
                        fontWeight: FontWeight.w600,
                      ),
                      trailing: selected
                          ? const Icon(
                              Icons.check_circle_rounded,
                              color: AppColors.accent,
                            )
                          : const Icon(Icons.chevron_right_rounded),
                      onTap: () => Navigator.of(context).pop(workspace),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}
