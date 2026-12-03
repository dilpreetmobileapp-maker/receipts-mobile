import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Persistence for the selected receipts company `public_id`.
abstract interface class WorkspaceIdStorage {
  Future<String?> read();
  Future<void> write(String id);
  Future<void> clear();
}

class SecureWorkspaceIdStorage implements WorkspaceIdStorage {
  SecureWorkspaceIdStorage({FlutterSecureStorage? storage})
      : _storage = storage ??
            const FlutterSecureStorage(
              iOptions: IOSOptions(
                accessibility: KeychainAccessibility.first_unlock_this_device,
              ),
            );

  static const String _key = 'fb_workspace_id';

  final FlutterSecureStorage _storage;

  @override
  Future<String?> read() => _storage.read(key: _key);

  @override
  Future<void> write(String id) => _storage.write(key: _key, value: id);

  @override
  Future<void> clear() => _storage.delete(key: _key);
}

class InMemoryWorkspaceIdStorage implements WorkspaceIdStorage {
  InMemoryWorkspaceIdStorage([this._id]);

  String? _id;

  @override
  Future<String?> read() async => _id;

  @override
  Future<void> write(String id) async => _id = id;

  @override
  Future<void> clear() async => _id = null;
}

/// In-memory + persisted selection of the receipts company (`public_id`).
///
/// The interceptor reads [id] on every receipts request. Persistence survives
/// app restarts so the user is not asked again for the same company.
class WorkspaceStore {
  WorkspaceStore([WorkspaceIdStorage? storage])
      : _storage = storage ?? SecureWorkspaceIdStorage();

  final WorkspaceIdStorage _storage;
  String? _id;

  /// Selected workspace `public_id`, or null when none is chosen.
  String? get id => _id;
  bool get hasId => _id != null && _id!.isNotEmpty;

  Future<void> restore() async {
    try {
      _id = await _storage.read();
    } catch (_) {
      // Secure storage can be unavailable in tests / restricted devices.
      _id = null;
    }
  }

  Future<void> select(String publicId) async {
    final id = publicId.trim();
    if (id.isEmpty) return;
    _id = id;
    try {
      await _storage.write(id);
    } catch (_) {
      // Keep the in-memory selection so the header still works this session.
    }
  }

  /// Clears the selection (e.g. on sign-out).
  Future<void> clear() async {
    _id = null;
    try {
      await _storage.clear();
    } catch (_) {}
  }
}
