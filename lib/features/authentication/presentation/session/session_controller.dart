import 'package:flutter/foundation.dart';

import '../../../../core/common/result.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/network/workspace_store.dart';
import '../../domain/entities/auth_user.dart';
import '../../domain/usecases/session_usecases.dart';

enum SessionStatus { unknown, authenticated, unauthenticated }

/// App-wide authentication state. The router listens to it for redirects.
class SessionController extends ChangeNotifier {
  SessionController({
    required RestoreSessionUseCase restoreSession,
    required GetCurrentUserUseCase getCurrentUser,
    required SignOutUseCase signOut,
    required ClearSessionUseCase clearSession,
    WorkspaceStore? workspaceStore,
    Future<void> Function()? onSessionEnded,
  })  : _restoreSession = restoreSession,
        _getCurrentUser = getCurrentUser,
        _signOut = signOut,
        _clearSession = clearSession,
        _workspaceStore = workspaceStore,
        _onSessionEnded = onSessionEnded;

  final RestoreSessionUseCase _restoreSession;
  final GetCurrentUserUseCase _getCurrentUser;
  final SignOutUseCase _signOut;
  final ClearSessionUseCase _clearSession;
  final WorkspaceStore? _workspaceStore;
  final Future<void> Function()? _onSessionEnded;

  static const String sessionExpiredMessage =
      'Your session has ended. Please sign in again.';

  SessionStatus _status = SessionStatus.unknown;
  AuthUser? _user;
  String? _notice;
  Future<void>? _restoring;
  bool _isSigningOut = false;

  SessionStatus get status => _status;
  bool get isAuthenticated => _status == SessionStatus.authenticated;

  /// Null when signed in but SSO could not be reached at startup.
  AuthUser? get user => _user;
  bool get isSigningOut => _isSigningOut;

  /// Validates any stored token. Safe to call repeatedly.
  Future<void> restore() => _restoring ??= _restore();

  Future<void> _restore() async {
    final result = await _restoreSession();
    result.when(
      success: (user) => user == null
          ? _setStatus(SessionStatus.unauthenticated)
          : setAuthenticated(user),
      onFailure: (failure) {
        if (_endsSession(failure)) {
          _notice = failure.message;
          _user = null;
          _setStatus(SessionStatus.unauthenticated);
        } else {
          // SSO unreachable (503 / offline): keep the token, stay signed in.
          _setStatus(SessionStatus.authenticated);
        }
      },
    );
  }

  void setAuthenticated(AuthUser user) {
    _user = user;
    _notice = null;
    _setStatus(SessionStatus.authenticated, force: true);
  }

  /// Re-fetches `/auth/me` (e.g. after the plan changes).
  Future<void> reloadUser() async {
    if (!isAuthenticated) return;
    final result = await _getCurrentUser();
    switch (result) {
      case Success(:final data):
        _user = data;
        notifyListeners();
      case Error(:final failure) when failure is PermissionFailure:
        await expire(message: failure.message);
      case Error():
        break;
    }
  }

  Future<void> signOut() async {
    if (_isSigningOut) return;
    _isSigningOut = true;
    notifyListeners();
    await _signOut();
    await _endWorkspaceSession();
    _isSigningOut = false;
    _user = null;
    _setStatus(SessionStatus.unauthenticated, force: true);
  }

  /// Ends the session locally after SSO rejected the token.
  Future<void> expire({String message = sessionExpiredMessage}) async {
    await _clearSession();
    await _endWorkspaceSession();
    if (_status == SessionStatus.unauthenticated) return;
    _user = null;
    _notice = message;
    _setStatus(SessionStatus.unauthenticated);
  }

  Future<void> _endWorkspaceSession() async {
    await _workspaceStore?.clear();
    await _onSessionEnded?.call();
  }

  /// Returns a one-off message for the sign-in screen, then clears it.
  String? consumeNotice() {
    final notice = _notice;
    _notice = null;
    return notice;
  }

  bool _endsSession(Failure failure) =>
      failure is AuthFailure || failure is PermissionFailure;

  void _setStatus(SessionStatus status, {bool force = false}) {
    if (!force && _status == status) return;
    _status = status;
    notifyListeners();
  }
}
