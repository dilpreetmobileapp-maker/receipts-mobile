/// Identity providers offered by SSO `GET /auth/oauth/{provider}/start`.
enum SocialProvider {
  google('google', 'Google'),
  microsoft('microsoft', 'Microsoft');

  const SocialProvider(this.id, this.label);

  /// Path segment SSO expects.
  final String id;
  final String label;
}
