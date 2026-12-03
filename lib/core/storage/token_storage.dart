import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Persistence for the SSO access token.
abstract interface class TokenStorage {
  Future<String?> read();
  Future<void> write(String token);
  Future<void> clear();
}

/// Keychain (iOS) / Keystore-backed (Android) storage. The API contract
/// forbids keeping the token in shared preferences.
class SecureTokenStorage implements TokenStorage {
  SecureTokenStorage({FlutterSecureStorage? storage})
      : _storage = storage ??
            const FlutterSecureStorage(
              iOptions: IOSOptions(
                accessibility: KeychainAccessibility.first_unlock_this_device,
              ),
            );

  static const String _key = 'fb_access_token';

  final FlutterSecureStorage _storage;

  @override
  Future<String?> read() => _storage.read(key: _key);

  @override
  Future<void> write(String token) => _storage.write(key: _key, value: token);

  @override
  Future<void> clear() => _storage.delete(key: _key);
}

class InMemoryTokenStorage implements TokenStorage {
  InMemoryTokenStorage([this._token]);

  String? _token;

  @override
  Future<String?> read() async => _token;

  @override
  Future<void> write(String token) async => _token = token;

  @override
  Future<void> clear() async => _token = null;
}

/// Holds the active token in memory and mirrors it to [TokenStorage] when
/// the user chose to stay signed in.
class TokenStore {
  TokenStore(this._storage);

  final TokenStorage _storage;
  String? _token;
  bool _persist = true;

  String? get token => _token;
  bool get hasToken => _token != null;

  Future<void> restore() async {
    _token = await _storage.read();
  }

  Future<void> save(String token, {required bool persist}) async {
    _persist = persist;
    _token = token;
    if (persist) {
      await _storage.write(token);
    } else {
      await _storage.clear();
    }
  }

  /// Swaps in a renewed token, keeping the current persistence mode.
  /// Ignored when signed out so a late response cannot revive a session.
  Future<void> replace(String token) async {
    if (_token == null || _token == token) return;
    _token = token;
    if (_persist) await _storage.write(token);
  }

  Future<void> clear() async {
    _token = null;
    await _storage.clear();
  }
}
