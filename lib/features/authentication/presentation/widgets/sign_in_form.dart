import 'package:flutter/material.dart';

import '../../../../core/colors/app_colors.dart';
import '../../../../core/dimensions/app_radius.dart';
import '../../../../core/dimensions/app_sizes.dart';
import '../../../../core/dimensions/app_spacing.dart';
import '../../../../shared/buttons/primary_button.dart';
import '../../../../shared/spacing/gaps.dart';
import '../../../../shared/textfields/app_text_field.dart';
import '../../../../shared/textfields/password_text_field.dart';
import '../../../../shared/widgets/app_text.dart';
import '../viewmodels/sign_in_view_model.dart';

class SignInForm extends StatelessWidget {
  const SignInForm({
    super.key,
    required this.viewModel,
    required this.emailController,
    required this.passwordController,
    required this.onSubmit,
    this.onResendActivation,
    this.emailFocusNode,
    this.passwordFocusNode,
  });

  final SignInViewModel viewModel;
  final TextEditingController emailController;
  final TextEditingController passwordController;
  final VoidCallback onSubmit;
  final VoidCallback? onResendActivation;
  final FocusNode? emailFocusNode;
  final FocusNode? passwordFocusNode;

  @override
  Widget build(BuildContext context) {
    return AutofillGroup(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (viewModel.notice != null) ...[
            _FormBanner(message: viewModel.notice!, isError: false),
            const VGap.md(),
          ],
          AppTextField(
            controller: emailController,
            focusNode: emailFocusNode,
            label: 'Email',
            hintText: 'you@company.com',
            prefixIcon: Icons.mail_outline_rounded,
            errorText: viewModel.emailError,
            enabled: !viewModel.isLoading,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.email],
            autocorrect: false,
            textCapitalization: TextCapitalization.none,
            onChanged: viewModel.updateEmail,
            onSubmitted: (_) => passwordFocusNode?.requestFocus(),
          ),
          const VGap.md(),
          PasswordTextField(
            controller: passwordController,
            focusNode: passwordFocusNode,
            errorText: viewModel.passwordError,
            enabled: !viewModel.isLoading,
            textInputAction: TextInputAction.done,
            onChanged: viewModel.updatePassword,
            onSubmitted: (_) => onSubmit(),
          ),
          const VGap.xs(),
          _RememberForgotRow(
            rememberMe: viewModel.rememberMe,
            enabled: !viewModel.isLoading,
            onRememberChanged: (value) =>
                viewModel.toggleRememberMe(value: value),
            onForgotPassword: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Forgot password — coming soon'),
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
          ),
          if (viewModel.formError != null) ...[
            const VGap.md(),
            _FormBanner(message: viewModel.formError!),
            if (viewModel.canResendActivation && onResendActivation != null)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: viewModel.isResending ? null : onResendActivation,
                  icon: viewModel.isResending
                      ? const SizedBox.square(
                          dimension: 14,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.mark_email_unread_outlined, size: 18),
                  label: const AppText(
                    'Resend activation email',
                    variant: AppTextVariant.link,
                  ),
                ),
              ),
          ],
          const VGap.md(),
          PrimaryButton(
            label: 'Sign in',
            trailingIcon: Icons.arrow_forward_rounded,
            isLoading: viewModel.isLoading,
            onPressed: viewModel.canSubmit ? onSubmit : null,
          ),
        ],
      ),
    );
  }
}

class _RememberForgotRow extends StatelessWidget {
  const _RememberForgotRow({
    required this.rememberMe,
    required this.enabled,
    required this.onRememberChanged,
    required this.onForgotPassword,
  });

  final bool rememberMe;
  final bool enabled;
  final ValueChanged<bool?> onRememberChanged;
  final VoidCallback onForgotPassword;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: SizedBox(
            height: AppSizes.minTouchTarget,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: AppSizes.checkboxSize,
                  height: AppSizes.checkboxSize,
                  child: Checkbox(
                    value: rememberMe,
                    onChanged: enabled ? onRememberChanged : null,
                  ),
                ),
                const SizedBox(width: 9),
                Flexible(
                  child: GestureDetector(
                    onTap: enabled
                        ? () => onRememberChanged(!rememberMe)
                        : null,
                    child: const AppText(
                      'Remember me',
                      variant: AppTextVariant.bodySecondary,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        TextButton(
          onPressed: enabled ? onForgotPassword : null,
          style: TextButton.styleFrom(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.xs,
              vertical: AppSpacing.xs,
            ),
            minimumSize: const Size(0, AppSizes.minTouchTarget),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          child: const AppText(
            'Forgot password?',
            variant: AppTextVariant.link,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

class _FormBanner extends StatelessWidget {
  const _FormBanner({required this.message, this.isError = true});

  final String message;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: isError ? AppColors.errorSurface : AppColors.successSurface,
        borderRadius: AppRadius.container,
        border: Border.all(
          color: isError
              ? AppColors.error.withValues(alpha: 0.25)
              : AppColors.successBorder,
        ),
      ),
      child: Row(
        children: [
          Icon(
            isError ? Icons.error_outline : Icons.check_circle_outline,
            size: 18,
            color: isError ? AppColors.error : AppColors.success,
          ),
          const HGap.xs(),
          Expanded(
            child: AppText(
              message,
              variant: AppTextVariant.caption,
              color: isError ? AppColors.error : AppColors.success,
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
