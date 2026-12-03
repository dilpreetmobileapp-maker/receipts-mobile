import 'exceptions.dart';

/// Domain-level failure types for Clean Architecture error handling.
sealed class Failure {
  const Failure(this.message, {this.code});

  final String message;
  final String? code;
}

final class NetworkFailure extends Failure {
  const NetworkFailure([
    super.message = 'No internet connection. Check your network and try again.',
  ]);
}

/// Credentials rejected or session ended. The user must sign in again.
final class AuthFailure extends Failure {
  const AuthFailure([super.message = 'Authentication failed.', String? code])
      : super(code: code);
}

/// Signed in, but not allowed to perform this action.
final class PermissionFailure extends Failure {
  const PermissionFailure(super.message, {super.code});
}

/// The current plan does not include the required entitlement.
final class EntitlementFailure extends Failure {
  const EntitlementFailure(super.message, {this.upgradeUrl, super.code});

  final String? upgradeUrl;
}

/// Credentials were accepted but two-step verification is on: finish with
/// the authenticator code at `POST /auth/mfa/verify`.
final class MfaRequiredFailure extends Failure {
  const MfaRequiredFailure(this.challengeToken, {this.rememberMe = true})
      : super(
          'Enter the code from your authenticator app.',
          code: ApiErrorCodes.mfaRequired,
        );

  /// Valid for 5 minutes.
  final String challengeToken;
  final bool rememberMe;
}

final class ValidationFailure extends Failure {
  const ValidationFailure(super.message, {super.code});
}

/// Temporary outage (503). The session is still valid — retry later.
final class ServiceUnavailableFailure extends Failure {
  const ServiceUnavailableFailure(super.message, {super.code});
}

final class ServerFailure extends Failure {
  const ServerFailure([super.message = 'Something went wrong on our side.']);
}

final class UnsupportedFailure extends Failure {
  const UnsupportedFailure(super.message);
}

final class CancelledFailure extends Failure {
  const CancelledFailure([super.message = 'Request cancelled.']);
}

final class UnexpectedFailure extends Failure {
  const UnexpectedFailure([super.message = 'An unexpected error occurred.']);
}
