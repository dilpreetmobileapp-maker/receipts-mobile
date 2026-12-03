/// Named route path constants.
abstract final class AppRoutes {
  static const String splash = '/';
  static const String signIn = '/sign-in';

  /// Sign in with [email] prefilled after creating an account.
  static String signInAfterSignUp(String email) => Uri(
        path: signIn,
        queryParameters: {'email': email, 'registered': '1'},
      ).toString();
  /// Authenticator code step; needs an `MfaRequiredFailure` as `extra`.
  static const String twoStep = '/sign-in/verify';
  static const String createAccount = '/create-account';
  static const String forgotPassword = '/forgot-password';
  static const String home = '/home';
  static const String receiptsLaunch = '/receipts/launch';
  static const String receipts = '/receipts';
  static const String chooseAccountingSoftware =
      '/receipts/choose-accounting-software';
  static const String receiptDetailPattern = '/receipt/:id';
  static const String pricing = '/pricing';

  static String receiptDetail(String id) =>
      '/receipt/${Uri.encodeComponent(id)}';

  /// Reachable without a session.
  static const Set<String> public = {
    signIn,
    twoStep,
    createAccount,
    forgotPassword,
    pricing,
  };

  /// Signed-in users are sent home from these.
  static const Set<String> authOnly = {
    signIn,
    twoStep,
    createAccount,
    forgotPassword,
  };
}
