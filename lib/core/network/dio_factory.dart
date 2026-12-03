import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../config/app_environment.dart';
import '../storage/token_storage.dart';
import 'auth_interceptor.dart';
import 'token_refresher.dart';
import 'workspace_interceptor.dart';
import 'workspace_store.dart';

abstract final class DioFactory {
  static Dio create({
    required String baseUrl,
    required AppEnvironment environment,
    required TokenStore tokenStore,
    required TokenRefresher refresher,
    HttpClientAdapter? httpClientAdapter,
    WorkspaceStore? workspaceStore,
  }) {
    final dio = Dio(
      BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: environment.connectTimeout,
        receiveTimeout: environment.receiveTimeout,
        sendTimeout: environment.receiveTimeout,
        responseType: ResponseType.json,
        headers: const {'Accept': 'application/json'},
      ),
    );
    if (httpClientAdapter != null) dio.httpClientAdapter = httpClientAdapter;

    dio.interceptors.add(
      AuthInterceptor(
        tokenStore: tokenStore,
        refresher: refresher,
        client: () => dio,
      ),
    );
    if (workspaceStore != null) {
      dio.interceptors.add(WorkspaceInterceptor(workspaceStore));
    }
    if (kDebugMode) dio.interceptors.add(_SafeLogInterceptor());
    return dio;
  }
}

/// Debug-only logging that never prints headers or bodies (tokens, passwords).
class _SafeLogInterceptor extends Interceptor {
  @override
  void onResponse(
    Response<dynamic> response,
    ResponseInterceptorHandler handler,
  ) {
    debugPrint(
      '[API] ${response.requestOptions.method} '
      '${response.requestOptions.uri.path} → ${response.statusCode}',
    );
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    debugPrint(
      '[API] ${err.requestOptions.method} ${err.requestOptions.uri.path} '
      '→ ${err.response?.statusCode ?? err.type.name}',
    );
    handler.next(err);
  }
}
