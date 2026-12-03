import 'package:flutter/foundation.dart';

import '../../../../core/common/result.dart';
import '../../../../core/network/workspace_store.dart';
import '../../domain/entities/workspace.dart';
import '../../domain/repositories/receipts_repository.dart';
import '../../domain/usecases/receipt_usecases.dart';

/// Whether multi-company receipts is available and a company is chosen.
enum WorkspacePhase {
  /// Still calling `GET /api/workspaces`.
  loading,

  /// Server has no `/api/workspaces` (404) — keep the old single-tenant flow.
  unsupported,

  /// Catalog loaded and a company is selected (or there is only one).
  ready,

  /// Several companies and none chosen yet.
  needsSelection,

  /// API returned an empty list.
  empty,

  /// Network / server error while loading the catalog.
  error,
}

/// App-wide selected company for receipts. The Dio interceptor reads the
/// same [WorkspaceStore] so every receipts call carries `X-Workspace-Id`.
class WorkspaceController extends ChangeNotifier {
  WorkspaceController({
    required ListWorkspacesUseCase listWorkspaces,
    required WorkspaceStore store,
  })  : _listWorkspaces = listWorkspaces,
        _store = store;

  final ListWorkspacesUseCase _listWorkspaces;
  final WorkspaceStore _store;

  WorkspacePhase _phase = WorkspacePhase.loading;
  List<Workspace> _workspaces = const [];
  Workspace? _selected;
  String? _error;
  bool _disposed = false;
  Future<void>? _loading;

  WorkspacePhase get phase => _phase;
  List<Workspace> get workspaces => List.unmodifiable(_workspaces);
  Workspace? get selected => _selected;
  String? get error => _error;
  bool get isLoading => _phase == WorkspacePhase.loading;

  /// Upload / inbox may call the API (header present, or feature unsupported).
  bool get canOperate =>
      _phase == WorkspacePhase.ready || _phase == WorkspacePhase.unsupported;

  /// User must pick a company before uploading or browsing.
  bool get needsSelection => _phase == WorkspacePhase.needsSelection;

  bool get canSwitch =>
      _phase == WorkspacePhase.ready && _workspaces.length > 1;

  /// Loads (or reloads) the catalog and restores a saved selection when valid.
  Future<void> load({bool force = false}) {
    if (!force && _loading != null) return _loading!;
    return _loading = _load().whenComplete(() => _loading = null);
  }

  Future<void> _load() async {
    _phase = WorkspacePhase.loading;
    _error = null;
    _notify();

    await _store.restore();
    final result = await _listWorkspaces();
    if (_disposed) return;

    switch (result) {
      case Error(:final failure):
        _workspaces = const [];
        _selected = null;
        _error = failure.message;
        _phase = WorkspacePhase.error;
      case Success(:final data):
        await _applyCatalog(data);
    }
    _notify();
  }

  Future<void> _applyCatalog(WorkspaceCatalog catalog) async {
    if (!catalog.supported) {
      _workspaces = const [];
      _selected = null;
      _phase = WorkspacePhase.unsupported;
      return;
    }

    _workspaces = catalog.workspaces;
    if (_workspaces.isEmpty) {
      _selected = null;
      _phase = WorkspacePhase.empty;
      return;
    }

    // Prefer server active company, then locally saved selection.
    final preferredId = catalog.activeCompanyId ?? _store.id;
    final match = preferredId == null
        ? null
        : _workspaces.where((w) => w.publicId == preferredId).firstOrNull;
    if (match != null) {
      if (_store.id != match.publicId) {
        await _store.select(match.publicId);
        if (_disposed) return;
      }
      _selected = match;
      _phase = WorkspacePhase.ready;
      return;
    }

    if (_workspaces.length == 1) {
      await _store.select(_workspaces.single.publicId);
      if (_disposed) return;
      _selected = _workspaces.single;
      _phase = WorkspacePhase.ready;
      return;
    }

    final defaulted = _workspaces.where((w) => w.isDefault).firstOrNull;
    if (defaulted != null) {
      await _store.select(defaulted.publicId);
      if (_disposed) return;
      _selected = defaulted;
      _phase = WorkspacePhase.ready;
      return;
    }

    _selected = null;
    _phase = WorkspacePhase.needsSelection;
  }

  Future<void> select(Workspace workspace) async {
    await _store.select(workspace.publicId);
    if (_disposed) return;
    _selected = workspace;
    _phase = WorkspacePhase.ready;
    _error = null;
    _notify();
  }

  /// Clears the in-memory and persisted company (call on sign-out).
  Future<void> clear() async {
    await _store.clear();
    if (_disposed) return;
    _selected = null;
    _workspaces = const [];
    _error = null;
    _phase = WorkspacePhase.loading;
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
