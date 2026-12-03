enum ApiErrorType {
  network,
  timeout,
  cancelled,
  badRequest,
  unauthorized,
  forbidden,
  notFound,
  payloadTooLarge,
  validation,
  tooManyRequests,
  serviceUnavailable,
  server,
  invalidResponse,
  unknown,
}

/// Normalised error raised by the data layer for any failed API call.
class ApiException implements Exception {
  const ApiException({
    required this.type,
    required this.message,
    this.statusCode,
    this.code,
    this.upgradeUrl,
  });

  final ApiErrorType type;
  final String message;
  final int? statusCode;

  /// Machine-readable `detail.error`, e.g. `email_not_verified`.
  final String? code;
  final String? upgradeUrl;

  @override
  String toString() => 'ApiException($type, $statusCode, $code): $message';
}

abstract final class ApiErrorCodes {
  static const String emailNotVerified = 'email_not_verified';
  static const String passwordNotSet = 'password_not_set';
  static const String entitlementRequired = 'entitlement_required';
  static const String authUnavailable = 'auth_unavailable';
  static const String mfaRequired = 'mfa_required';
  static const String invalidCode = 'invalid_code';
  static const String mfaChallengeExpired = 'mfa_challenge_expired';
  static const String mfaLocked = 'mfa_locked';
  static const String invalidGrant = 'invalid_grant';
  static const String mobileOAuthDisabled = 'mobile_oauth_disabled';

  /// Raised client-side, as on the website, when no FinanceBee Accounts
  /// organisation can be linked.
  static const String noOrganisation = 'no_organisation';
}
