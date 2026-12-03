/// Runtime configuration. Override at build time with `--dart-define`,
/// e.g. `--dart-define=SSO_BASE_URL=https://auth.staging.financebee.co.uk`.
class AppEnvironment {
  const AppEnvironment({
    required this.ssoBaseUrl,
    required this.receiptsBaseUrl,
    required this.pricingUrl,
    this.oauthCallbackUrl = defaultOAuthCallbackUrl,
    this.connectTimeout = const Duration(seconds: 15),
    this.receiveTimeout = const Duration(seconds: 30),
    this.uploadTimeout = const Duration(minutes: 2),
  });

  factory AppEnvironment.fromDefines() {
    return const AppEnvironment(
      ssoBaseUrl: String.fromEnvironment(
        'SSO_BASE_URL',
        defaultValue: 'https://auth.financebee.co.uk',
      ),
      receiptsBaseUrl: String.fromEnvironment(
        'RECEIPTS_BASE_URL',
        defaultValue: 'https://receipts.financebee.co.uk',
      ),
      pricingUrl: String.fromEnvironment(
        'PRICING_URL',
        defaultValue: 'https://financebee.co.uk/pricing',
      ),
      oauthCallbackUrl: String.fromEnvironment(
        'OAUTH_CALLBACK_URL',
        defaultValue: defaultOAuthCallbackUrl,
      ),
    );
  }

  /// Scheme must match the `CallbackActivity` intent filter in
  /// `AndroidManifest.xml`.
  static const String defaultOAuthCallbackUrl = 'financebee://auth/callback';

  final String ssoBaseUrl;
  final String receiptsBaseUrl;
  final String pricingUrl;

  /// Where SSO sends the browser after Google / Microsoft sign-in.
  final String oauthCallbackUrl;
  final Duration connectTimeout;
  final Duration receiveTimeout;
  final Duration uploadTimeout;
}
