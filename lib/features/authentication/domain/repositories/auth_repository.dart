import '../../../../core/common/result.dart';
import '../entities/auth_user.dart';
import '../entities/social_provider.dart';

/// Auth contract — implementations live in the data layer.
abstract interface class AuthRepository {
  /// `POST /auth/login` then `GET /auth/me`. When [rememberMe] is false the
  /// token is kept in memory only. Fails with [MfaRequiredFailure] when the
  /// account has two-step verification on.
  Future<Result<AuthUser>> signIn({
    required String email,
    required String password,
    bool rememberMe = true,
  });

  /// Google / Microsoft via SSO OAuth (PKCE) in the system browser, then
  /// `POST /auth/oauth/mobile/token` and `GET /auth/me`. Fails with
  /// [CancelledFailure] when the user backs out and [MfaRequiredFailure]
  /// when two-step verification is on.
  Future<Result<AuthUser>> signInWithProvider(SocialProvider provider);

  /// `POST /auth/mfa/verify` with the challenge from [MfaRequiredFailure]
  /// and an authenticator or recovery [code], then `GET /auth/me`.
  Future<Result<AuthUser>> verifyMfa({
    required String challengeToken,
    required String code,
    bool rememberMe = true,
  });

  /// `POST /auth/register`. The account stays unverified until the emailed
  /// activation link is opened, so no session is started here.
  Future<Result<void>> signUp({
    required String fullName,
    required String email,
    required String password,
  });

  /// `POST /auth/resend-activation`. Always succeeds server-side.
  Future<Result<void>> resendActivation(String email);

  /// Loads a stored token and validates it with `GET /auth/me`.
  /// Succeeds with `null` when no token is stored.
  Future<Result<AuthUser?>> restoreSession();

  /// `GET /auth/me` for the current token.
  Future<Result<AuthUser>> getCurrentUser();

  /// `POST /auth/logout`, then clears local credentials regardless of outcome.
  Future<Result<void>> signOut();

  /// Drops local credentials without contacting the server.
  Future<void> clearLocalSession();
}
