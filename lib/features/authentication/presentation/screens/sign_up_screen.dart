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
import '../viewmodels/sign_up_view_model.dart';
import '../widgets/auth_shell.dart';
import '../widgets/auth_tab_switcher.dart';
import '../widgets/sign_in_footer.dart';
import '../widgets/sign_up_form.dart';
import '../widgets/social_auth_section.dart';

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  late final TextEditingController _fullNameController;
  late final TextEditingController _emailController;
  late final TextEditingController _passwordController;
  late final TextEditingController _confirmPasswordController;
  late final FocusNode _fullNameFocus;
  late final FocusNode _emailFocus;
  late final FocusNode _passwordFocus;
  late final FocusNode _confirmPasswordFocus;

  @override
  void initState() {
    super.initState();
    _fullNameController = TextEditingController();
    _emailController = TextEditingController();
    _passwordController = TextEditingController();
    _confirmPasswordController = TextEditingController();
    _fullNameFocus = FocusNode();
    _emailFocus = FocusNode();
    _passwordFocus = FocusNode();
    _confirmPasswordFocus = FocusNode();
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _fullNameFocus.dispose();
    _emailFocus.dispose();
    _passwordFocus.dispose();
    _confirmPasswordFocus.dispose();
    super.dispose();
  }

  Future<void> _handleSubmit(SignUpViewModel vm) async {
    context.hideKeyboard();
    final success = await vm.submit();
    if (!mounted) return;
    if (success) {
      context.go(AppRoutes.signInAfterSignUp(vm.registeredEmail!));
    }
  }

  void _onTabChanged(AuthTab tab) {
    if (tab == AuthTab.signIn) {
      context.go(AppRoutes.signIn);
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<SignUpViewModel>();
    final keyboardOpen = Responsive.isKeyboardVisible(context);

    return AuthShell(
      title: 'Create account',
      subtitle: AppConstants.signUpTagline,
      heroBottomPadding: 64,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AuthTabSwitcher(
            activeTab: vm.activeTab,
            onChanged: _onTabChanged,
          ),
          const SizedBox(height: 18),
          SignUpForm(
            viewModel: vm,
            fullNameController: _fullNameController,
            emailController: _emailController,
            passwordController: _passwordController,
            confirmPasswordController: _confirmPasswordController,
            fullNameFocusNode: _fullNameFocus,
            emailFocusNode: _emailFocus,
            passwordFocusNode: _passwordFocus,
            confirmPasswordFocusNode: _confirmPasswordFocus,
            onSubmit: () => _handleSubmit(vm),
            onTermsPressed: () {
              context.showSnack('Terms and Conditions — coming soon');
            },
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
