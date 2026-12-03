import 'dart:convert';

import 'package:dio/dio.dart';

import '../../../../core/common/result.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../../core/errors/failure_mapper.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/storage/token_storage.dart';
import '../../domain/entities/auth_user.dart';
import '../../domain/entities/social_provider.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_remote_datasource.dart';
import '../models/auth_user_model.dart';
import '../services/oauth_browser.dart';
import '../services/pkce.dart';

class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl({
    required AuthRemoteDataSource remote,
    required TokenStore tokenStore,
    OAuthBrowser oauthBrowser = const SystemOAuthBrowser(),
    String oauthCallbackUrl = 'financebee://auth/callback',
  })  : _remote = remote,
        _tokens = tokenStore,
        _browser = oauthBrowser,
        _callbackUrl = Uri.parse(oauthCallbackUrl);

  final AuthRemoteDataSource _remote;
  final TokenStore _tokens;
  final OAuthBrowser _browser;
  final Uri _callbackUrl;

  static const String _invalidCredentials =
      'Incorrect email or password. Please try again.';
  static const String _emailNotVerified =
      'Please verify your email first. Open the activation link we sent to '
      'your inbox, then sign in.';
  static const String _passwordNotSet =
      'Finish setting your password from the email we sent, then sign in.';
  static const String _emailTaken =
      'An account with this email already exists. Please sign in instead.';

  @override
  Future<Result<AuthUser>> signIn({
    required String email,
    required String password,
    bool rememberMe = true,
  }) async {
    final login = await guardResult(
      () => _remote.login(email: email, password: password),
    );
    return switch (login) {
      Error(:final failure) => Error(_signInFailure(failure)),
      Success(:final data) => _finishLogin(data, persist: rememberMe),
    };
  }

  @override
  Future<Result<AuthUser>> verifyMfa({
    required String challengeToken,
    required String code,
    bool rememberMe = true,
  }) async {
    final verify = await guardResult(
      () => _remote.verifyMfa(challengeToken: challengeToken, code: code),
    );
    return switch (verify) {
      Error(:final failure) => Error(_mfaFailure(failure)),
      Success(:final data) => _finishLogin(data, persist: rememberMe),
    };
  }

  /// Stores the session token and loads the user, or hands back the MFA
  /// challenge when two-step verification is on.
  Future<Result<AuthUser>> _finishLogin(
    LoginResponseModel login, {
    required bool persist,
  }) async {
    final challenge = login.challengeToken;
    if (challenge != null) {
      return Error(MfaRequiredFailure(challenge, rememberMe: persist));
    }
    await _tokens.save(login.accessToken!, persist: persist);
    final user = await getCurrentUser();
    if (user is Error) await _tokens.clear();
    return user;
  }

  @override
  Future<Result<AuthUser>> signInWithProvider(SocialProvider provider) async {
    final pkce = PkcePair.generate();
    final start = await guardResult(
      () => _remote.oauthStart(
        provider.id,
        next: _callbackUrl.toString(),
        codeChallenge: pkce.challenge,
      ),
    );
    final Uri authUrl;
    switch (start) {
      case Error(:final failure):
        return Error(failure);
      case Success(:final data):
        final parsed = Uri.tryParse(data);
        if (parsed == null || !parsed.hasScheme) {
          return const Error(ServerFailure('We received an unexpected response.'));
        }
        authUrl = parsed;
    }

    // SSO only honours `next` values it allows; otherwise the browser would
    // finish on the website and never come back to the app.
    if (!_returnsToApp(authUrl)) {
      return Error(UnsupportedFailure(_socialNotEnabled(provider)));
    }

    final Uri callback;
    try {
      callback = await _browser.authenticate(
        authUrl,
        callbackScheme: _callbackUrl.scheme,
      );
    } on OAuthCancelled {
      return const Error(CancelledFailure('Sign-in cancelled.'));
    } catch (_) {
      return Error(
        UnexpectedFailure(
          'Could not open ${provider.label} sign-in. Please try again.',
        ),
      );
    }

    // The deep link only ever carries a one-time code (or an error), never a
    // session token.
    final params = callback.queryParameters;
    final error = params['error'];
    if (error != null && error.isNotEmpty) {
      return Error(AuthFailure(_describeOAuthError(error, provider), error));
    }
    final code = params['code'];
    if (code == null || code.isEmpty) {
      return Error(
        AuthFailure(
          '${provider.label} sign-in did not finish. Please try again.',
        ),
      );
    }

    final redeem = await guardResult(
      () => _remote.oauthMobileToken(code: code, codeVerifier: pkce.verifier),
    );
    return switch (redeem) {
      Error(:final failure) => Error(_redeemFailure(failure, provider)),
      Success(:final data) => _finishLogin(data, persist: true),
    };
  }

  /// Reads the `next` SSO signed into the OAuth `state` JWT.
  bool _returnsToApp(Uri authUrl) {
    final state = authUrl.queryParameters['state'];
    final parts = state?.split('.');
    if (parts == null || parts.length < 2) return true;
    try {
      final payload = jsonDecode(
        utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))),
      );
      final next = payload is Map ? payload['next'] : null;
      if (next is! String) return true;
      final target = Uri.tryParse(next);
      return target != null &&
          target.scheme == _callbackUrl.scheme &&
          target.host == _callbackUrl.host;
    } catch (_) {
      return true;
    }
  }

  static String _socialNotEnabled(SocialProvider provider) =>
      '${provider.label} sign-in for the app is not enabled on the FinanceBee '
      'sign-in service yet. Please use your email and password for now.';

  static String _describeOAuthError(String error, SocialProvider provider) {
    final name = provider.label;
    return switch (error) {
      'access_denied' => '$name sign-in was cancelled.',
      'unverified_email' || 'missing_profile' =>
        'Your $name account has no verified email address. Verify it with '
            '$name, or sign in with your email and password.',
      'account_inactive' =>
        'This FinanceBee account is deactivated. Please contact support.',
      'provider_rejected' ||
      'token_exchange_failed' ||
      'missing_access_token' ||
      'userinfo_fetch_failed' ||
      'oauth_failed' =>
        'Could not finish signing in with $name. Please try again.',
      _ => 'Could not sign you in with $name. Please try again.',
    };
  }

  static Failure _redeemFailure(Failure failure, SocialProvider provider) {
    return switch (failure.code) {
      ApiErrorCodes.invalidGrant => AuthFailure(
          'Your ${provider.label} sign-in expired. Please try again.',
          ApiErrorCodes.invalidGrant,
        ),
      ApiErrorCodes.mobileOAuthDisabled => UnsupportedFailure(
          '${provider.label} sign-in is not available right now. '
          'Please use your email and password.',
        ),
      _ => failure,
    };
  }

  static Failure _mfaFailure(Failure failure) {
    return switch (failure.code) {
      ApiErrorCodes.invalidCode => const ValidationFailure(
          'That code is not correct. Check your authenticator app and try '
          'again.',
          code: ApiErrorCodes.invalidCode,
        ),
      ApiErrorCodes.mfaChallengeExpired => const AuthFailure(
          'This sign-in timed out. Please sign in again.',
          ApiErrorCodes.mfaChallengeExpired,
        ),
      _ => failure,
    };
  }

  @override
  Future<Result<void>> signUp({
    required String fullName,
    required String email,
    required String password,
  }) async {
    try {
      await _remote.register(
        fullName: fullName,
        email: email,
        password: password,
      );
      return const Success(null);
    } on DioException catch (e) {
      if (e.response?.statusCode == 409) {
        return const Error(ValidationFailure(_emailTaken, code: 'email_taken'));
      }
      return Error(FailureMapper.map(e));
    } catch (e) {
      return Error(FailureMapper.map(e));
    }
  }

  @override
  Future<Result<void>> resendActivation(String email) {
    return guardResult(() => _remote.resendActivation(email));
  }

  /// SSO answers 403 with `email_not_verified` / `password_not_set` as the
  /// detail string or code.
  static Failure _signInFailure(Failure failure) {
    if (failure is AuthFailure) return const AuthFailure(_invalidCredentials);
    if (failure is PermissionFailure) {
      final hint = '${failure.code ?? ''} ${failure.message}'.toLowerCase();
      if (hint.contains(ApiErrorCodes.emailNotVerified) ||
          hint.contains('not verified')) {
        return const PermissionFailure(
          _emailNotVerified,
          code: ApiErrorCodes.emailNotVerified,
        );
      }
      if (hint.contains(ApiErrorCodes.passwordNotSet)) {
        return const PermissionFailure(
          _passwordNotSet,
          code: ApiErrorCodes.passwordNotSet,
        );
      }
    }
    return failure;
  }

  @override
  Future<Result<AuthUser?>> restoreSession() async {
    await _tokens.restore();
    if (!_tokens.hasToken) return const Success(null);

    final result = await getCurrentUser();
    switch (result) {
      case Success(:final data):
        return Success(data);
      case Error(:final failure):
        if (failure is AuthFailure || failure is PermissionFailure) {
          await _tokens.clear();
        }
        return Error(failure);
    }
  }

  @override
  Future<Result<AuthUser>> getCurrentUser() {
    return guardResult(() async => (await _remote.me()).toEntity());
  }

  @override
  Future<Result<void>> signOut() async {
    try {
      if (_tokens.hasToken) await _remote.logout();
    } catch (_) {
      // Logout always clears locally, even when the server call fails.
    } finally {
      await _tokens.clear();
    }
    return const Success(null);
  }

  @override
  Future<void> clearLocalSession() => _tokens.clear();
}
