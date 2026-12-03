import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../../core/config/app_environment.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../../core/utils/extensions/context_extensions.dart';
import '../../../../core/utils/external_links.dart';
import '../../../../core/utils/responsive.dart';
import '../models/auth_tab.dart';
import '../session/session_controller.dart';
import '../viewmodels/sign_in_view_model.dart';
import '../widgets/auth_shell.dart';
import '../widgets/auth_tab_switcher.dart';
import '../widgets/sign_in_footer.dart';
import '../widgets/sign_in_form.dart';
import '../widgets/social_auth_section.dart';

class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key, this.initialEmail, this.justRegistered = false});

  /// Prefilled email, e.g. right after creating an account.
  final String? initialEmail;
  final bool justRegistered;

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  late final TextEditingController _emailController;
  late final TextEditingController _passwordController;
  late final FocusNode _emailFocus;
  late final FocusNode _passwordFocus;

  @override
  void initState() {
    super.initState();
    final email = widget.initialEmail?.trim() ?? '';
    _emailController = TextEditingController(text: email);
    _passwordController = TextEditingController();
    _emailFocus = FocusNode();
    _passwordFocus = FocusNode();
    if (email.isNotEmpty) {
      final vm = context.read<SignInViewModel>();
      widget.justRegistered ? vm.showAccountCreated(email) : vm.updateEmail(email);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _showSessionNotice());
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _emailFocus.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  void _showSessionNotice() {
    if (!mounted) return;
    final notice = context.read<SessionController>().consumeNotice();
    if (notice != null) context.showSnack(notice, isError: true);
  }

  Future<void> _handleSubmit(SignInViewModel vm) async {
    context.hideKeyboard();
    // On success the session flips to authenticated and the router redirects.
    await vm.submit();
    final challenge = vm.takeMfaChallenge();
    if (challenge != null && mounted) {
      context.push(AppRoutes.twoStep, extra: challenge);
    }
  }

  Future<void> _resendActivation(SignInViewModel vm) async {
    final message = await vm.resendActivation();
    if (mounted) context.showSnack(message);
  }

  void _onTabChanged(AuthTab tab) {
    if (tab == AuthTab.createAccount) {
      context.go(AppRoutes.createAccount);
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<SignInViewModel>();
    final keyboardOpen = Responsive.isKeyboardVisible(context);

    return AuthShell(
      title: 'Welcome back',
      subtitle: AppConstants.appTagline,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AuthTabSwitcher(
            activeTab: vm.activeTab,
            onChanged: _onTabChanged,
          ),
          const SizedBox(height: 22),
          SignInForm(
            viewModel: vm,
            emailController: _emailController,
            passwordController: _passwordController,
            emailFocusNode: _emailFocus,
            passwordFocusNode: _passwordFocus,
            onSubmit: () => _handleSubmit(vm),
            onResendActivation: () => _resendActivation(vm),
          ),
          const SizedBox(height: 22),
          SocialAuthSection(enabled: !vm.isLoading),
          if (!keyboardOpen) ...[
            const SizedBox(height: 14),
            AuthFooter(
              onBackToHome: () =>
                  ExternalLinks.open(context, ExternalLinks.website),
              onViewPricing: () => ExternalLinks.open(
                context,
                context.read<AppEnvironment>().pricingUrl,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
