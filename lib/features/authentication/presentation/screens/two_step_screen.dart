import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../../core/colors/app_colors.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../../core/utils/extensions/context_extensions.dart';
import '../../../../shared/buttons/primary_button.dart';
import '../../../../shared/spacing/gaps.dart';
import '../../../../shared/textfields/app_text_field.dart';
import '../../../../shared/widgets/app_text.dart';
import '../viewmodels/two_step_view_model.dart';
import '../widgets/auth_shell.dart';

/// Asks for the authenticator (or recovery) code after a sign-in that
/// returned an MFA challenge.
class TwoStepScreen extends StatefulWidget {
  const TwoStepScreen({super.key});

  @override
  State<TwoStepScreen> createState() => _TwoStepScreenState();
}

class _TwoStepScreenState extends State<TwoStepScreen> {
  final _controller = TextEditingController();
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focus.requestFocus();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _submit(TwoStepViewModel vm) async {
    context.hideKeyboard();
    await vm.submit();
  }

  void _toggleRecovery(TwoStepViewModel vm) {
    _controller.clear();
    vm.toggleRecoveryCode();
    _focus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<TwoStepViewModel>();
    final recovery = vm.useRecoveryCode;

    return AuthShell(
      title: 'Two-step verification',
      subtitle: recovery
          ? 'Enter one of the recovery codes you saved when you turned on '
              'two-step verification.'
          : 'Enter the 6-digit code from your authenticator app.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppTextField(
            key: ValueKey(recovery),
            controller: _controller,
            focusNode: _focus,
            label: recovery ? 'Recovery code' : 'Authentication code',
            hintText: recovery ? 'xxxx-xxxx' : '123456',
            prefixIcon:
                recovery ? Icons.key_outlined : Icons.verified_user_outlined,
            errorText: vm.error,
            enabled: !vm.isLoading && !vm.expired,
            keyboardType:
                recovery ? TextInputType.visiblePassword : TextInputType.number,
            textInputAction: TextInputAction.done,
            autofillHints: recovery ? null : const [AutofillHints.oneTimeCode],
            autocorrect: false,
            enableSuggestions: false,
            inputFormatters: recovery
                ? [LengthLimitingTextInputFormatter(32)]
                : [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(
                      TwoStepViewModel.authenticatorCodeLength,
                    ),
                  ],
            onChanged: vm.updateCode,
            onSubmitted: (_) => _submit(vm),
          ),
          const VGap.md(),
          if (vm.expired)
            PrimaryButton(
              label: 'Back to sign in',
              icon: Icons.arrow_back_rounded,
              onPressed: () => context.go(AppRoutes.signIn),
            )
          else
            PrimaryButton(
              label: 'Verify',
              trailingIcon: Icons.arrow_forward_rounded,
              isLoading: vm.isLoading,
              onPressed: vm.canSubmit ? () => _submit(vm) : null,
            ),
          const VGap.sm(),
          if (!vm.expired)
            TextButton(
              onPressed: vm.isLoading ? null : () => _toggleRecovery(vm),
              child: AppText(
                recovery
                    ? 'Use your authenticator app instead'
                    : 'Use a recovery code instead',
                variant: AppTextVariant.link,
              ),
            ),
          TextButton(
            onPressed: vm.isLoading ? null : () => context.go(AppRoutes.signIn),
            child: const AppText(
              'Cancel',
              variant: AppTextVariant.bodySecondary,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
