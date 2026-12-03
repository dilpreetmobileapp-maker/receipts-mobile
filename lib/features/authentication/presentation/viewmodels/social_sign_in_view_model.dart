import 'package:flutter/foundation.dart';

import '../../../../core/common/result.dart';
import '../../../../core/errors/failures.dart';
import '../../domain/entities/social_provider.dart';
import '../../domain/usecases/sign_in_usecase.dart';
import '../session/session_controller.dart';

/// Google / Microsoft buttons on the sign-in and create-account screens.
class SocialSignInViewModel extends ChangeNotifier {
  SocialSignInViewModel({
    required SocialSignInUseCase socialSignIn,
    required SessionController session,
  })  : _socialSignIn = socialSignIn,
        _session = session;

  final SocialSignInUseCase _socialSignIn;
  final SessionController _session;

  SocialProvider? _busyProvider;
  MfaRequiredFailure? _pendingMfa;
  bool _disposed = false;

  /// Provider whose browser sign-in is in progress, if any.
  SocialProvider? get busyProvider => _busyProvider;
  bool get isBusy => _busyProvider != null;

  /// The challenge from the last [signIn] when two-step verification is on.
  /// Returned once.
  MfaRequiredFailure? takeMfaChallenge() {
    final challenge = _pendingMfa;
    _pendingMfa = null;
    return challenge;
  }

  /// Returns a message to show, or `null` on success, user cancel, or when
  /// [takeMfaChallenge] has a second step to finish.
  Future<String?> signIn(SocialProvider provider) async {
    if (isBusy) return null;
    _busyProvider = provider;
    _notify();

    final result = await _socialSignIn(provider);
    if (_disposed) return null;
    _busyProvider = null;
    _notify();

    switch (result) {
      case Success(:final data):
        _session.setAuthenticated(data);
        return null;
      case Error(:final failure) when failure is MfaRequiredFailure:
        _pendingMfa = failure;
        return null;
      case Error(:final failure):
        return failure is CancelledFailure ? null : failure.message;
    }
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
