import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../../core/colors/app_colors.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../../core/utils/extensions/context_extensions.dart';
import '../../../../shared/brand/social_logos.dart';
import '../../../../shared/buttons/secondary_button.dart';
import '../../../../shared/widgets/app_text.dart';
import '../../domain/entities/social_provider.dart';
import '../viewmodels/social_sign_in_view_model.dart';

/// "Or continue with" Google / Microsoft. Needs a [SocialSignInViewModel]
/// above it; on success the session flips and the router redirects.
class SocialAuthSection extends StatelessWidget {
  const SocialAuthSection({super.key, this.enabled = true});

  /// False while the email form is submitting.
  final bool enabled;

  Future<void> _start(BuildContext context, SocialProvider provider) async {
    context.hideKeyboard();
    final vm = context.read<SocialSignInViewModel>();
    final message = await vm.signIn(provider);
    if (!context.mounted) return;
    final challenge = vm.takeMfaChallenge();
    if (challenge != null) {
      context.push(AppRoutes.twoStep, extra: challenge);
    } else if (message != null) {
      context.showSnack(message, isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<SocialSignInViewModel>();
    final busy = vm.busyProvider;
    final canTap = enabled && busy == null;

    return Column(
      children: [
        const _OrDivider(),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: SecondaryButton(
                label: 'Google',
                leading: const GoogleLogo(),
                expanded: true,
                height: 50,
                isLoading: busy == SocialProvider.google,
                isEnabled: canTap,
                onPressed: () => _start(context, SocialProvider.google),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: SecondaryButton(
                label: 'Microsoft',
                leading: const MicrosoftLogo(),
                expanded: true,
                height: 50,
                isLoading: busy == SocialProvider.microsoft,
                isEnabled: canTap,
                onPressed: () => _start(context, SocialProvider.microsoft),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _OrDivider extends StatelessWidget {
  const _OrDivider();

  @override
  Widget build(BuildContext context) {
    return const Row(
      children: [
        Expanded(child: Divider(color: AppColors.border, thickness: 1, height: 1)),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 12),
          child: AppText('Or continue with', variant: AppTextVariant.eyebrow),
        ),
        Expanded(child: Divider(color: AppColors.border, thickness: 1, height: 1)),
      ],
    );
  }
}
