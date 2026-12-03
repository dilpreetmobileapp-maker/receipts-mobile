import 'package:dio/dio.dart';

import '../storage/token_storage.dart';
import 'api_headers.dart';
import 'token_refresher.dart';

/// Applies the FinanceBee mobile session rules to every request:
///
/// * attaches `Authorization: Bearer <token>` (plus the SSO `token` cookie
///   when [RequestFlags.sessionCookie] is set);
/// * stores any renewed token from the `X-Access-Token` response header;
/// * on 401, refreshes once via SSO and retries the original call once.
class AuthInterceptor extends Interceptor {
  AuthInterceptor({
    required TokenStore tokenStore,
    required TokenRefresher refresher,
    required Dio Function() client,
  })  : _tokenStore = tokenStore,
        _refresher = refresher,
        _client = client;

  final TokenStore _tokenStore;
  final TokenRefresher _refresher;
  final Dio Function() _client;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final token = _tokenStore.token;
    if (options.extra[RequestFlags.skipAuth] != true && token != null) {
      options.headers[ApiHeaders.authorization] = ApiHeaders.bearer(token);
      if (options.extra[RequestFlags.sessionCookie] == true) {
        options.headers[ApiHeaders.cookie] = ApiHeaders.ssoSessionCookie(token);
      }
      options.extra[RequestFlags.sentToken] = token;
    }
    handler.next(options);
  }

  @override
  Future<void> onResponse(
    Response<dynamic> response,
    ResponseInterceptorHandler handler,
  ) async {
    await _storeRenewedToken(response);
    handler.next(response);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    await _storeRenewedToken(err.response);

    final options = err.requestOptions;
    final sentToken = options.extra[RequestFlags.sentToken] as String?;
    final shouldRefresh = err.response?.statusCode == 401 &&
        sentToken != null &&
        options.extra[RequestFlags.retried] != true &&
        options.extra[RequestFlags.skipRefresh] != true;

    if (!shouldRefresh) {
      handler.next(err);
      return;
    }

    try {
      final renewed = await _refresher.refreshFrom(sentToken);
      if (renewed == null) {
        handler.next(err);
        return;
      }
      handler.resolve(await _retry(options));
    } on DioException catch (retryError) {
      handler.next(retryError);
    }
  }

  Future<Response<dynamic>> _retry(RequestOptions options) {
    final data = options.data;
    final retryOptions = options.copyWith(
      data: data is FormData ? data.clone() : data,
      extra: {...options.extra, RequestFlags.retried: true},
    );
    return _client().fetch<dynamic>(retryOptions);
  }

  Future<void> _storeRenewedToken(Response<dynamic>? response) async {
    final renewed = response?.headers.value(ApiHeaders.accessToken);
    if (renewed != null && renewed.isNotEmpty) {
      await _tokenStore.replace(renewed);
    }
  }
}
