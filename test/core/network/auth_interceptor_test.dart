import 'package:dio/dio.dart';
import 'package:finance_bee/core/config/app_environment.dart';
import 'package:finance_bee/core/network/api_headers.dart';
import 'package:finance_bee/core/network/dio_factory.dart';
import 'package:finance_bee/core/network/token_refresher.dart';
import 'package:finance_bee/core/storage/token_storage.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_api.dart';

void main() {
  const env = AppEnvironment(
    ssoBaseUrl: 'https://sso.test',
    receiptsBaseUrl: 'https://receipts.test',
    pricingUrl: 'https://financebee.co.uk/pricing',
  );

  late FakeApiAdapter api;
  late InMemoryTokenStorage storage;
  late TokenStore tokens;
  late int expiredCalls;
  late int refreshCalls;
  late Dio dio;

  setUp(() async {
    api = FakeApiAdapter();
    storage = InMemoryTokenStorage('old-token');
    tokens = TokenStore(storage);
    await tokens.restore();
    expiredCalls = 0;
    refreshCalls = 0;

    final refresher = TokenRefresher(
      tokenStore: tokens,
      refresh: (current) async {
        refreshCalls++;
        final response = await dio.post<dynamic>(
          '/auth/refresh',
          options: Options(
            headers: {'Authorization': 'Bearer $current'},
            extra: const {RequestFlags.skipAuth: true},
          ),
        );
        return (response.data as Map)['access_token'] as String;
      },
      onSessionExpired: () async {
        expiredCalls++;
        await tokens.clear();
      },
    );
    dio = DioFactory.create(
      baseUrl: env.ssoBaseUrl,
      environment: env,
      tokenStore: tokens,
      refresher: refresher,
      httpClientAdapter: api,
    );
  });

  test('attaches the stored Bearer token', () async {
    api.on('GET', '/auth/me', (_) => FakeReply(200, FakePayloads.ssoUser()));

    await dio.get<dynamic>('/auth/me');

    expect(bearerOf(api.requests.single), 'old-token');
  });

  test('sends the SSO session cookie only when asked to', () async {
    api.on('GET', '/api/x', (_) => const FakeReply(200, {}));

    await dio.get<dynamic>('/api/x');
    await dio.get<dynamic>(
      '/api/x',
      options: Options(extra: const {RequestFlags.sessionCookie: true}),
    );

    expect(api.requests.first.headers.containsKey('Cookie'), isFalse);
    expect(api.requests.last.headers['Cookie'], 'token=old-token');
    expect(bearerOf(api.requests.last), 'old-token');
  });

  test('retry after refresh sends the renewed session cookie', () async {
    api
      ..on('GET', '/api/x', (request) {
        return request.headers['Cookie'] == 'token=new-token'
            ? const FakeReply(200, {})
            : const FakeReply(401, {'detail': 'Invalid token'});
      })
      ..on(
        'POST',
        '/auth/refresh',
        (_) => FakeReply(200, FakePayloads.token('new-token')),
      );

    final response = await dio.get<dynamic>(
      '/api/x',
      options: Options(extra: const {RequestFlags.sessionCookie: true}),
    );

    expect(response.statusCode, 200);
    expect(api.calls('GET', '/api/x'), hasLength(2));
  });

  test('replaces the token when X-Access-Token is returned', () async {
    api.on(
      'GET',
      '/auth/me',
      (_) => FakeReply(
        200,
        FakePayloads.ssoUser(),
        const {'X-Access-Token': 'renewed-token'},
      ),
    );

    await dio.get<dynamic>('/auth/me');

    expect(tokens.token, 'renewed-token');
    expect(await storage.read(), 'renewed-token');
  });

  test('on 401 refreshes once and retries the request once', () async {
    api
      ..on('GET', '/auth/me', (request) {
        return bearerOf(request) == 'new-token'
            ? FakeReply(200, FakePayloads.ssoUser())
            : const FakeReply(401, {'detail': 'Invalid token'});
      })
      ..on('POST', '/auth/refresh', (request) {
        expect(bearerOf(request), 'old-token');
        return FakeReply(200, FakePayloads.token('new-token'));
      });

    final response = await dio.get<dynamic>('/auth/me');

    expect(response.statusCode, 200);
    expect(refreshCalls, 1);
    expect(api.calls('GET', '/auth/me'), hasLength(2));
    expect(tokens.token, 'new-token');
  });

  test('concurrent 401s share a single refresh', () async {
    api
      ..on('GET', '/auth/me', (request) {
        return bearerOf(request) == 'new-token'
            ? FakeReply(200, FakePayloads.ssoUser())
            : const FakeReply(401, {'detail': 'Invalid token'});
      })
      ..on('POST', '/auth/refresh',
          (_) => FakeReply(200, FakePayloads.token('new-token')));

    await Future.wait([
      dio.get<dynamic>('/auth/me'),
      dio.get<dynamic>('/auth/me'),
      dio.get<dynamic>('/auth/me'),
    ]);

    expect(refreshCalls, 1);
  });

  test('refresh 401 clears the session and does not retry', () async {
    api
      ..on('GET', '/auth/me',
          (_) => const FakeReply(401, {'detail': 'Token has been revoked'}))
      ..on('POST', '/auth/refresh',
          (_) => const FakeReply(401, {'detail': 'Invalid token'}));

    await expectLater(
      dio.get<dynamic>('/auth/me'),
      throwsA(isA<DioException>()
          .having((e) => e.response?.statusCode, 'status', 401)),
    );
    expect(expiredCalls, 1);
    expect(tokens.token, isNull);
    expect(api.calls('GET', '/auth/me'), hasLength(1));
  });

  test('503 auth_unavailable keeps the session', () async {
    api.on(
      'GET',
      '/auth/me',
      (_) => const FakeReply(503, {
        'detail': {
          'error': 'auth_unavailable',
          'message': "Can't reach the sign-in service right now.",
        },
      }),
    );

    await expectLater(dio.get<dynamic>('/auth/me'), throwsA(isA<DioException>()));
    expect(refreshCalls, 0);
    expect(expiredCalls, 0);
    expect(tokens.token, 'old-token');
  });

  test('a still-failing retry is not refreshed again', () async {
    api
      ..on('GET', '/auth/me',
          (_) => const FakeReply(401, {'detail': 'Not authenticated'}))
      ..on('POST', '/auth/refresh',
          (_) => FakeReply(200, FakePayloads.token('new-token')));

    await expectLater(dio.get<dynamic>('/auth/me'), throwsA(isA<DioException>()));
    expect(refreshCalls, 1);
    expect(api.calls('GET', '/auth/me'), hasLength(2));
  });
}
