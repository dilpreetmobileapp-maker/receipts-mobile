import 'package:flutter/material.dart';

import '../../../../core/colors/app_colors.dart';
import '../../../../core/dimensions/app_radius.dart';
import '../../../../core/dimensions/app_spacing.dart';
import '../../../../shared/spacing/gaps.dart';
import '../../../../shared/widgets/app_text.dart';
import '../../domain/entities/accounting_connection.dart';

/// Lets the user pick which FinanceBee Accounts organisation to link.
Future<ClickEntryOrganisation?> showOrganisationPicker(
  BuildContext context,
  List<ClickEntryOrganisation> organisations,
) {
  return showModalBottomSheet<ClickEntryOrganisation>(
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
              const AppText(
                'Choose an organisation',
                variant: AppTextVariant.title,
                fontWeight: FontWeight.w800,
              ),
              const VGap.xs(),
              const AppText(
                'Receipts will be published as draft bills to this '
                'FinanceBee Accounts organisation.',
                variant: AppTextVariant.bodySecondary,
              ),
              const VGap.md(),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: organisations.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final organisation = organisations[index];
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(
                        Icons.apartment_rounded,
                        color: AppColors.financeBeeAccounts,
                      ),
                      title: AppText(
                        organisation.name,
                        variant: AppTextVariant.label,
                        fontWeight: FontWeight.w600,
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => Navigator.of(context).pop(organisation),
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
