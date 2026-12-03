import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../features/authentication/presentation/screens/sign_in_screen.dart';
import '../../features/authentication/presentation/screens/sign_up_screen.dart';
import '../../features/authentication/presentation/screens/two_step_screen.dart';
import '../../features/authentication/presentation/session/session_controller.dart';
import '../../features/authentication/presentation/viewmodels/sign_in_view_model.dart';
import '../../features/authentication/presentation/viewmodels/sign_up_view_model.dart';
import '../../features/authentication/presentation/viewmodels/social_sign_in_view_model.dart';
import '../../features/authentication/presentation/viewmodels/two_step_view_model.dart';
import '../../features/home/presentation/screens/home_screen.dart';
import '../../features/receipts/presentation/screens/choose_accounting_software_screen.dart';
import '../../features/receipts/presentation/screens/receipt_detail_screen.dart';
import '../../features/receipts/presentation/screens/receipts_launch_screen.dart';
import '../../features/receipts/presentation/screens/receipts_screen.dart';
import '../../features/receipts/presentation/viewmodels/accounting_connect_view_model.dart';
import '../../features/receipts/presentation/viewmodels/receipt_detail_view_model.dart';
import '../../features/receipts/presentation/viewmodels/receipt_inbox_view_model.dart';
import '../../features/receipts/presentation/viewmodels/receipt_upload_view_model.dart';
import '../../features/receipts/presentation/viewmodels/receipts_launch_view_model.dart';
import '../../features/splash/presentation/screens/splash_screen.dart';
import '../../shared/brand/brand_mark.dart';
import '../errors/failures.dart';
import 'app_routes.dart';

abstract final class AppRouter {
  static final GlobalKey<NavigatorState> rootNavigatorKey =
      GlobalKey<NavigatorState>();

  static GoRouter create(SessionController session) {
    return GoRouter(
      navigatorKey: rootNavigatorKey,
      initialLocation: AppRoutes.splash,
      refreshListenable: session,
      redirect: (context, state) => _guard(session, state.matchedLocation),
      routes: [
        GoRoute(
          path: AppRoutes.splash,
          name: 'splash',
          builder: (context, state) => const SplashScreen(),
        ),
        GoRoute(
          path: AppRoutes.signIn,
          name: 'sign-in',
          builder: (context, state) => MultiProvider(
            providers: [
              ChangeNotifierProvider(
                create: (context) => context.read<SignInViewModelFactory>()(),
              ),
              ChangeNotifierProvider(
                create: (context) =>
                    context.read<SocialSignInViewModelFactory>()(),
              ),
            ],
            child: SignInScreen(
              initialEmail: state.uri.queryParameters['email'],
              justRegistered: state.uri.queryParameters['registered'] == '1',
            ),
          ),
        ),
        GoRoute(
          path: AppRoutes.twoStep,
          name: 'two-step',
          redirect: (context, state) =>
              state.extra is MfaRequiredFailure ? null : AppRoutes.signIn,
          builder: (context, state) => ChangeNotifierProvider(
            create: (context) => context.read<TwoStepViewModelFactory>()(
              state.extra! as MfaRequiredFailure,
            ),
            child: const TwoStepScreen(),
          ),
        ),
        GoRoute(
          path: AppRoutes.createAccount,
          name: 'create-account',
          builder: (context, state) => MultiProvider(
            providers: [
              ChangeNotifierProvider(
                create: (context) => context.read<SignUpViewModelFactory>()(),
              ),
              ChangeNotifierProvider(
                create: (context) =>
                    context.read<SocialSignInViewModelFactory>()(),
              ),
            ],
            child: const SignUpScreen(),
          ),
        ),
        GoRoute(
          path: AppRoutes.forgotPassword,
          name: 'forgot-password',
          builder: (context, state) => const _PlaceholderScreen(
            title: 'Forgot password',
          ),
        ),
        GoRoute(
          path: AppRoutes.home,
          name: 'home',
          builder: (context, state) => const HomeScreen(),
        ),
        GoRoute(
          path: AppRoutes.receiptsLaunch,
          name: 'receipts-launch',
          builder: (context, state) => ChangeNotifierProvider(
            create: (context) =>
                context.read<ReceiptsLaunchViewModelFactory>()(),
            child: const ReceiptsLaunchScreen(),
          ),
        ),
        GoRoute(
          path: AppRoutes.chooseAccountingSoftware,
          name: 'choose-accounting-software',
          builder: (context, state) => ChangeNotifierProvider(
            create: (context) =>
                context.read<AccountingConnectViewModelFactory>()(),
            child: const ChooseAccountingSoftwareScreen(),
          ),
        ),
        GoRoute(
          path: AppRoutes.receipts,
          name: 'receipts',
          builder: (context, state) => MultiProvider(
            providers: [
              ChangeNotifierProvider(
                create: (context) =>
                    context.read<ReceiptUploadViewModelFactory>()(),
              ),
              ChangeNotifierProvider(
                create: (context) =>
                    context.read<ReceiptInboxViewModelFactory>()(),
              ),
            ],
            child: const ReceiptsScreen(),
          ),
        ),
        GoRoute(
          path: AppRoutes.receiptDetailPattern,
          name: 'receipt-detail',
          builder: (context, state) {
            final id = state.pathParameters['id'] ?? '';
            return ChangeNotifierProvider(
              key: ValueKey(id),
              create: (context) =>
                  context.read<ReceiptDetailViewModelFactory>()(id),
              child: const ReceiptDetailScreen(),
            );
          },
        ),
        GoRoute(
          path: AppRoutes.pricing,
          name: 'pricing',
          builder: (context, state) => const _PlaceholderScreen(
            title: 'Pricing',
          ),
        ),
      ],
      errorBuilder: (context, state) => Scaffold(
        body: Center(
          child: Text('Route not found: ${state.uri}'),
        ),
      ),
    );
  }

  /// Splash decides its own exit once the stored session is checked.
  static String? _guard(SessionController session, String location) {
    if (location == AppRoutes.splash) return null;

    return switch (session.status) {
      SessionStatus.unknown => AppRoutes.splash,
      SessionStatus.unauthenticated when !AppRoutes.public.contains(location) =>
        AppRoutes.signIn,
      SessionStatus.authenticated when AppRoutes.authOnly.contains(location) =>
        AppRoutes.home,
      _ => null,
    };
  }
}

/// Factory typedefs so Provider can create a fresh ViewModel per route.
typedef SignInViewModelFactory = SignInViewModel Function();
typedef SignUpViewModelFactory = SignUpViewModel Function();
typedef SocialSignInViewModelFactory = SocialSignInViewModel Function();
typedef TwoStepViewModelFactory = TwoStepViewModel Function(
  MfaRequiredFailure challenge,
);
typedef ReceiptUploadViewModelFactory = ReceiptUploadViewModel Function();
typedef ReceiptsLaunchViewModelFactory = ReceiptsLaunchViewModel Function();
typedef AccountingConnectViewModelFactory = AccountingConnectViewModel
    Function();
typedef ReceiptInboxViewModelFactory = ReceiptInboxViewModel Function();
typedef ReceiptDetailViewModelFactory = ReceiptDetailViewModel Function(
  String receiptId,
);

class _PlaceholderScreen extends StatelessWidget {
  const _PlaceholderScreen({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const BrandLockup(maxWidth: 260),
              const SizedBox(height: 28),
              Text(
                '$title — coming soon',
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
