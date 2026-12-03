import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../../../core/colors/app_colors.dart';
import '../../../../core/constants/validation_constants.dart';
import '../../../../core/dimensions/app_radius.dart';
import '../../../../core/dimensions/app_spacing.dart';
import '../../../../core/typography/app_typography.dart';
import '../../../../shared/buttons/primary_button.dart';
import '../../../../shared/spacing/gaps.dart';
import '../../../../shared/textfields/app_text_field.dart';
import '../../../../shared/textfields/password_text_field.dart';
import '../../../../shared/widgets/app_text.dart';
import '../viewmodels/sign_up_view_model.dart';

class SignUpForm extends StatelessWidget {
  const SignUpForm({
    super.key,
    required this.viewModel,
    required this.fullNameController,
    required this.emailController,
    required this.passwordController,
    required this.confirmPasswordController,
    required this.onSubmit,
    this.fullNameFocusNode,
    this.emailFocusNode,
    this.passwordFocusNode,
    this.confirmPasswordFocusNode,
    this.onTermsPressed,
  });

  final SignUpViewModel viewModel;
  final TextEditingController fullNameController;
  final TextEditingController emailController;
  final TextEditingController passwordController;
  final TextEditingController confirmPasswordController;
  final VoidCallback onSubmit;
  final FocusNode? fullNameFocusNode;
  final FocusNode? emailFocusNode;
  final FocusNode? passwordFocusNode;
  final FocusNode? confirmPasswordFocusNode;
  final VoidCallback? onTermsPressed;

  @override
  Widget build(BuildContext context) {
    return AutofillGroup(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppTextField(
            controller: fullNameController,
            focusNode: fullNameFocusNode,
            label: 'Full name',
            hintText: 'Jane Doe',
            prefixIcon: Icons.person_outline_rounded,
            errorText: viewModel.fullNameError,
            enabled: !viewModel.isLoading,
            keyboardType: TextInputType.name,
            textInputAction: TextInputAction.next,
            textCapitalization: TextCapitalization.words,
            autofillHints: const [AutofillHints.name],
            onChanged: viewModel.updateFullName,
            onSubmitted: (_) => emailFocusNode?.requestFocus(),
          ),
          const VGap.md(),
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
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.newPassword],
            onChanged: viewModel.updatePassword,
            onSubmitted: (_) => confirmPasswordFocusNode?.requestFocus(),
          ),
          if (viewModel.passwordError == null) ...[
            const VGap.xs(),
            ValueListenableBuilder<TextEditingValue>(
              valueListenable: passwordController,
              builder: (_, value, _) =>
                  _PasswordRequirements(password: value.text),
            ),
          ],
          const VGap.md(),
          PasswordTextField(
            controller: confirmPasswordController,
            focusNode: confirmPasswordFocusNode,
            label: 'Confirm password',
            hintText: 'Repeat password',
            prefixIcon: Icons.shield_outlined,
            errorText: viewModel.confirmPasswordError,
            enabled: !viewModel.isLoading,
            textInputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.newPassword],
            onChanged: viewModel.updateConfirmPassword,
            onSubmitted: (_) => onSubmit(),
          ),
          const VGap.sm(),
          _TermsAgreement(onTermsPressed: onTermsPressed),
          if (viewModel.formError != null) ...[
            const VGap.md(),
            _FormErrorBanner(message: viewModel.formError!),
          ],
          const VGap.lg(),
          PrimaryButton(
            label: 'Create account',
            trailingIcon: Icons.arrow_forward_rounded,
            isLoading: viewModel.isLoading,
            onPressed: viewModel.canSubmit ? onSubmit : null,
          ),
        ],
      ),
    );
  }
}

/// Live checklist chips under the password field (8+ chars, uppercase, digit).
class _PasswordRequirements extends StatelessWidget {
  const _PasswordRequirements({required this.password});

  final String password;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        _RequirementChip(
          label: '${ValidationConstants.minPasswordLength}+ characters',
          met: password.length >= ValidationConstants.minPasswordLength,
        ),
        _RequirementChip(
          label: '1 uppercase',
          met: ValidationConstants.uppercasePattern.hasMatch(password),
        ),
        _RequirementChip(
          label: '1 number',
          met: ValidationConstants.digitPattern.hasMatch(password),
        ),
      ],
    );
  }
}

class _RequirementChip extends StatelessWidget {
  const _RequirementChip({required this.label, required this.met});

  final String label;
  final bool met;

  @override
  Widget build(BuildContext context) {
    final fg = met ? AppColors.success : AppColors.textTertiary;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: met ? AppColors.successSurface : AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(
          color: met ? AppColors.successBorder : AppColors.border,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            met ? Icons.check_rounded : Icons.circle_outlined,
            size: met ? 13 : 11,
            color: fg,
          ),
          const SizedBox(width: 5),
          AppText(
            label,
            variant: AppTextVariant.caption,
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: fg,
          ),
        ],
      ),
    );
  }
}

class _TermsAgreement extends StatefulWidget {
  const _TermsAgreement({this.onTermsPressed});

  final VoidCallback? onTermsPressed;

  @override
  State<_TermsAgreement> createState() => _TermsAgreementState();
}

class _TermsAgreementState extends State<_TermsAgreement> {
  late final TapGestureRecognizer _termsRecognizer;

  @override
  void initState() {
    super.initState();
    _termsRecognizer = TapGestureRecognizer()
      ..onTap = () => widget.onTermsPressed?.call();
  }

  @override
  void didUpdateWidget(covariant _TermsAgreement oldWidget) {
    super.didUpdateWidget(oldWidget);
    _termsRecognizer.onTap = () => widget.onTermsPressed?.call();
  }

  @override
  void dispose() {
    _termsRecognizer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final baseStyle = AppTypography.caption.copyWith(
      fontSize: 13,
      color: AppColors.textSecondary,
      height: 1.5,
    );
    final linkStyle = baseStyle.copyWith(
      color: AppColors.textLink,
      fontWeight: FontWeight.w600,
    );

    return Text.rich(
      TextSpan(
        style: baseStyle,
        children: [
          const TextSpan(text: 'By creating an account you agree to our '),
          TextSpan(
            text: 'Terms and Conditions',
            style: linkStyle,
            recognizer: _termsRecognizer,
          ),
          const TextSpan(text: '.'),
        ],
      ),
      textAlign: TextAlign.left,
    );
  }
}

class _FormErrorBanner extends StatelessWidget {
  const _FormErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: AppColors.errorSurface,
        borderRadius: AppRadius.container,
        border: Border.all(color: AppColors.error.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline, size: 18, color: AppColors.error),
          const HGap.xs(),
          Expanded(
            child: AppText(
              message,
              variant: AppTextVariant.caption,
              color: AppColors.error,
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
