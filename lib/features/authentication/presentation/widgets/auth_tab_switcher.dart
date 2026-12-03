import 'package:flutter/material.dart';

import '../../../../core/colors/app_colors.dart';
import '../../../../core/dimensions/app_radius.dart';
import '../../../../shared/widgets/app_text.dart';
import '../models/auth_tab.dart';

class AuthTabSwitcher extends StatelessWidget {
  const AuthTabSwitcher({
    super.key,
    required this.activeTab,
    required this.onChanged,
  });

  final AuthTab activeTab;
  final ValueChanged<AuthTab> onChanged;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Authentication mode',
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: AppColors.surfaceMuted,
          borderRadius: AppRadius.segmented,
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            Expanded(
              child: _TabItem(
                label: 'Sign in',
                isActive: activeTab == AuthTab.signIn,
                onTap: () => onChanged(AuthTab.signIn),
              ),
            ),
            Expanded(
              child: _TabItem(
                label: 'Create account',
                isActive: activeTab == AuthTab.createAccount,
                onTap: () => onChanged(AuthTab.createAccount),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TabItem extends StatelessWidget {
  const _TabItem({
    required this.label,
    required this.isActive,
    required this.onTap,
  });

  final String label;
  final bool isActive;
  final VoidCallback onTap;

  static const _radius = BorderRadius.all(Radius.circular(9));

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: isActive,
      button: true,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: isActive ? null : onTap,
          borderRadius: _radius,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut,
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
            decoration: BoxDecoration(
              color: isActive ? AppColors.surface : Colors.transparent,
              borderRadius: _radius,
              boxShadow: isActive
                  ? [
                      BoxShadow(
                        color: const Color(0xFF001428).withValues(alpha: 0.1),
                        blurRadius: 2,
                        offset: const Offset(0, 1),
                      ),
                      const BoxShadow(color: AppColors.border, spreadRadius: 1),
                    ]
                  : null,
            ),
            child: Center(
              child: AppText(
                label,
                variant: AppTextVariant.label,
                fontSize: 14,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                color: isActive ? AppColors.textPrimary : AppColors.textTertiary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
