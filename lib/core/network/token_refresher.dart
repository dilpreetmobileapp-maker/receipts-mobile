import 'package:dio/dio.dart';

import '../storage/token_storage.dart';

typedef RefreshCall = Future<String> Function(String currentToken);
typedef SessionExpiredCallback = Future<void> Function();

/// Coordinates `POST /auth/refresh` so concurrent 401s trigger one refresh.
///
/// Returns the new token, or `null` when SSO rejected the refresh and the
/// session was ended. Transient errors (network, 503) are rethrown so the
/// caller keeps the session.
class TokenRefresher {
  TokenRefresher({
    required TokenStore tokenStore,
    required RefreshCall refresh,
    required SessionExpiredCallback onSessionExpired,
  })  : _tokenStore = tokenStore,
        _refresh = refresh,
        _onSessionExpired = onSessionExpired;

  final TokenStore _tokenStore;
  final RefreshCall _refresh;
  final SessionExpiredCallback _onSessionExpired;

  Future<String?>? _inFlight;

  Future<String?> refreshFrom(String failedToken) {
    final current = _tokenStore.token;
    if (current == null) return Future.value();
    if (current != failedToken) return Future.value(current);

    return _inFlight ??= _run(failedToken).whenComplete(() => _inFlight = null);
  }

  Future<String?> _run(String token) async {
    try {
      final renewed = await _refresh(token);
      await _tokenStore.replace(renewed);
      return renewed;
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) {
        await _onSessionExpired();
        return null;
      }
      rethrow;
    }
  }
}
