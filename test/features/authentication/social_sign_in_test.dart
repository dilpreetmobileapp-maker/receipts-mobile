import 'package:dio/dio.dart';
import 'package:finance_bee/core/common/result.dart';
import 'package:finance_bee/core/errors/failures.dart';
import 'package:finance_bee/core/storage/token_storage.dart';
import 'package:finance_bee/features/authentication/data/datasources/auth_remote_datasource.dart';
import 'package:finance_bee/features/authentication/data/repositories/auth_repository_impl.dart';
import 'package:finance_bee/features/authentication/data/services/oauth_browser.dart';
import 'package:finance_bee/features/authentication/data/services/pkce.dart';
import 'package:finance_bee/features/authentication/domain/entities/social_provider.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_api.dart';
import '../../helpers/fake_oauth.dart';

void main() {
  late FakeApiAdapter api;
  late InMemoryTokenStorage storage;
  late TokenStore tokens;

  setUp(() {
    api = FakeApiAdapter();
    storage = InMemoryTokenStorage();
    tokens = TokenStore(storage);
  });

  AuthRepositoryImpl repo(FakeOAuthBrowser browser) {
    final dio = Dio(BaseOptions(baseUrl: 'https://sso.test'))
      ..httpClientAdapter = api;
    return AuthRepositoryImpl(
      remote: AuthRemoteDataSourceImpl(dio),
      tokenStore: tokens,
      oauthBrowser: browser,
      oauthCallbackUrl: oauthCallback,
    );
  }

  group('PKCE', () {
    test('matches the RFC 7636 S256 example', () {
      expect(
        PkcePair.challengeFor('dBjftJeZ4CVP-mB92K27uhbUJU1p1r_wW1gFWFOEjXk'),
        'E9Melhoa2OwvFrEMTJguCHaoeK1t8URWbuGJSstw-cM',
      );
    });

    test('generates a fresh unreserved verifier and 43-char challenge', () {
      final a = PkcePair.generate();
      final b = PkcePair.generate();
      expect(a.verifier, matches(RegExp(r'^[A-Za-z0-9\-._~]{43,128}$')));
      expect(a.challenge, hasLength(43));
      expect(a.challenge, PkcePair.challengeFor(a.verifier));
      expect(a.verifier, isNot(b.verifier));
    });
  });

  /// SSO stand-in: remembers the challenge from /start and only redeems
  /// the deep-link code for the matching verifier.
  void stubStart({String next = oauthCallback}) {
    String? challenge;
    api.on('GET', '/auth/oauth/google/start', (request) {
      expect(request.queryParameters['next'], oauthCallback);
      expect(request.headers['X-FinanceBee-Client'], 'mobile');
      challenge = request.queryParameters['code_challenge'] as String?;
      return FakeReply(200, {
        'provider': 'google',
        'auth_url': authUrlWithNext(next),
      });
    });
    api.on('POST', '/auth/oauth/mobile/token', (request) {
      final body = request.data as Map;
      expect(request.headers['Authorization'], isNull);
      final matches = body['code'] == 'one-time' &&
          PkcePair.challengeFor(body['code_verifier'] as String) == challenge;
      return matches
          ? FakeReply(200, FakePayloads.token('jwt-g'))
          : const FakeReply(400, {
              'detail': {
                'error': 'invalid_grant',
                'message': 'This sign-in could not be completed.',
              },
            });
    });
  }

  test('PKCE: redeems the deep-link code with the verifier, then signs in',
      () async {
    stubStart();
    api.on('GET', '/auth/me', (_) => FakeReply(200, FakePayloads.ssoUser()));
    final browser = FakeOAuthBrowser(
      (_) async => Uri.parse('$oauthCallback?code=one-time'),
    );

    final result = await repo(browser).signInWithProvider(SocialProvider.google);

    expect(result, isA<Success<dynamic>>());
    expect(browser.opened.single.host, 'accounts.google.com');
    expect(browser.scheme, 'financebee');
    expect(api.calls('POST', '/auth/oauth/mobile/token'), hasLength(1));
    expect(tokens.token, 'jwt-g');
    expect(await storage.read(), 'jwt-g');
  });

  test('never takes a session token from the deep link itself', () async {
    stubStart();
    final browser = FakeOAuthBrowser(
      (_) async => Uri.parse('$oauthCallback?access_token=forged'),
    );

    final result = await repo(browser).signInWithProvider(SocialProvider.google);

    expect((result as Error).failure, isA<AuthFailure>());
    expect(api.calls('POST', '/auth/oauth/mobile/token'), isEmpty);
    expect(tokens.token, isNull);
  });

  test('an expired or reused code asks the user to start again', () async {
    stubStart();
    final browser = FakeOAuthBrowser(
      (_) async => Uri.parse('$oauthCallback?code=stale'),
    );

    final result = await repo(browser).signInWithProvider(SocialProvider.google);

    final failure = (result as Error).failure;
    expect(failure, isA<AuthFailure>());
    expect(failure.message, 'Your Google sign-in expired. Please try again.');
    expect(tokens.token, isNull);
  });

  test('two-step verification returns the challenge instead of a session',
      () async {
    stubStart();
    api.on(
      'POST',
      '/auth/oauth/mobile/token',
      (_) => const FakeReply(200, {
        'ok': true,
        'mfa_required': true,
        'challenge_token': 'mfa-challenge',
      }),
    );
    final browser = FakeOAuthBrowser(
      (_) async => Uri.parse('$oauthCallback?code=one-time'),
    );

    final result = await repo(browser).signInWithProvider(SocialProvider.google);

    final failure = (result as Error).failure;
    expect(failure, isA<MfaRequiredFailure>());
    expect((failure as MfaRequiredFailure).challengeToken, 'mfa-challenge');
    expect(tokens.token, isNull);
  });

  test('switched-off mobile social sign-in points to email and password',
      () async {
    stubStart();
    api.on(
      'POST',
      '/auth/oauth/mobile/token',
      (_) => const FakeReply(503, {
        'detail': {'error': 'mobile_oauth_disabled', 'message': 'Off'},
      }),
    );
    final browser = FakeOAuthBrowser(
      (_) async => Uri.parse('$oauthCallback?code=one-time'),
    );

    final result = await repo(browser).signInWithProvider(SocialProvider.google);

    final failure = (result as Error).failure;
    expect(failure, isA<UnsupportedFailure>());
    expect(failure.message, contains('email and password'));
  });

  test('user closing the browser is a silent cancel', () async {
    stubStart();
    final browser = FakeOAuthBrowser((_) async => throw const OAuthCancelled());

    final result = await repo(browser).signInWithProvider(SocialProvider.google);

    expect((result as Error).failure, isA<CancelledFailure>());
    expect(tokens.token, isNull);
  });

  test('provider error on the callback becomes an auth failure', () async {
    stubStart();
    final browser = FakeOAuthBrowser(
      (_) async => Uri.parse('$oauthCallback?error=access_denied'),
    );

    final result = await repo(browser).signInWithProvider(SocialProvider.google);

    final failure = (result as Error).failure;
    expect(failure, isA<AuthFailure>());
    expect(failure.message, 'Google sign-in was cancelled.');
  });

  test('explains a provider account without a verified email', () async {
    stubStart();
    final browser = FakeOAuthBrowser(
      (_) async => Uri.parse('$oauthCallback?error=unverified_email'),
    );

    final result = await repo(browser).signInWithProvider(SocialProvider.google);

    expect(
      (result as Error).failure.message,
      contains('no verified email address'),
    );
  });

  test('does not open the browser when SSO will not return to the app',
      () async {
    stubStart(next: '/');
    final browser = FakeOAuthBrowser((_) async => Uri.parse(oauthCallback));

    final result = await repo(browser).signInWithProvider(SocialProvider.google);

    expect((result as Error).failure, isA<UnsupportedFailure>());
    expect(browser.opened, isEmpty);
  });

  test('clears the token when /auth/me rejects it', () async {
    stubStart();
    api.on('GET', '/auth/me', (_) => const FakeReply(401, {'detail': 'nope'}));
    final browser = FakeOAuthBrowser(
      (_) async => Uri.parse('$oauthCallback?code=one-time'),
    );

    final result = await repo(browser).signInWithProvider(SocialProvider.google);

    expect(result, isA<Error<dynamic>>());
    expect(tokens.token, isNull);
    expect(await storage.read(), isNull);
  });

  group('two-step verification', () {
    test('password login with MFA on returns the challenge, no session',
        () async {
      api.on(
        'POST',
        '/auth/login',
        (_) => const FakeReply(200, {
          'ok': true,
          'mfa_required': true,
          'challenge_token': 'mfa-challenge',
        }),
      );

      final result = await repo(FakeOAuthBrowser((u) async => u)).signIn(
        email: 'jane@financebee.co.uk',
        password: 'secret123',
        rememberMe: false,
      );

      final failure = (result as Error).failure as MfaRequiredFailure;
      expect(failure.challengeToken, 'mfa-challenge');
      expect(failure.rememberMe, isFalse);
      expect(tokens.token, isNull);
      expect(api.calls('GET', '/auth/me'), isEmpty);
    });

    test('a valid code exchanges the challenge for a session', () async {
      api
        ..on('POST', '/auth/mfa/verify', (request) {
          expect(request.headers['X-FinanceBee-Client'], 'mobile');
          expect(request.data, {
            'challenge_token': 'mfa-challenge',
            'code': '123456',
          });
          return FakeReply(200, FakePayloads.token('jwt-mfa'));
        })
        ..on('GET', '/auth/me', (_) => FakeReply(200, FakePayloads.ssoUser()));

      final result = await repo(FakeOAuthBrowser((u) async => u)).verifyMfa(
        challengeToken: 'mfa-challenge',
        code: '123456',
      );

      expect(result, isA<Success<dynamic>>());
      expect(await storage.read(), 'jwt-mfa');
    });

    test('maps wrong, expired and locked codes', () async {
      final repository = repo(FakeOAuthBrowser((u) async => u));
      Future<Failure> verifyWith(FakeReply reply) async {
        api.on('POST', '/auth/mfa/verify', (_) => reply);
        final result = await repository.verifyMfa(
          challengeToken: 'mfa-challenge',
          code: '000000',
        );
        return (result as Error).failure;
      }

      final wrong = await verifyWith(const FakeReply(400, {
        'detail': {'error': 'invalid_code', 'message': 'Invalid code'},
      }));
      expect(wrong, isA<ValidationFailure>());
      expect(wrong.message, contains('That code is not correct'));

      final expired = await verifyWith(const FakeReply(401, {
        'detail': {'error': 'mfa_challenge_expired', 'message': 'Expired'},
      }));
      expect(expired.code, 'mfa_challenge_expired');
      expect(expired.message, contains('sign in again'));

      final locked = await verifyWith(const FakeReply(429, {
        'detail': {
          'error': 'mfa_locked',
          'message': 'Too many wrong codes. Try again in 60 seconds.',
          'retry_after': 60,
        },
      }));
      expect(locked.code, 'mfa_locked');
      expect(locked.message, 'Too many wrong codes. Try again in 60 seconds.');
      expect(tokens.token, isNull);
    });
  });
}
