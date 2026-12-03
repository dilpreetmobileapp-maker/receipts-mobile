import 'package:flutter/foundation.dart';

import '../../../../core/common/result.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../../core/errors/failures.dart';
import '../../domain/usecases/sign_in_usecase.dart';
import '../session/session_controller.dart';

/// Second sign-in step: an authenticator or recovery code for the
/// challenge returned by password or social sign-in.
class TwoStepViewModel extends ChangeNotifier {
  TwoStepViewModel({
    required MfaRequiredFailure challenge,
    required VerifyMfaUseCase verifyMfa,
    required SessionController session,
  })  : _challenge = challenge,
        _verifyMfa = verifyMfa,
        _session = session;

  final MfaRequiredFailure _challenge;
  final VerifyMfaUseCase _verifyMfa;
  final SessionController _session;

  static const int authenticatorCodeLength = 6;
  static final RegExp _authenticatorCode = RegExp(r'^\d{6}$');

  String _code = '';
  String? _error;
  bool _isLoading = false;
  bool _expired = false;
  bool _useRecoveryCode = false;
  bool _disposed = false;

  String get code => _code;
  String? get error => _error;
  bool get isLoading => _isLoading;

  /// The 5-minute challenge ran out; the user has to sign in again.
  bool get expired => _expired;
  bool get useRecoveryCode => _useRecoveryCode;
  bool get canSubmit => !_isLoading && !_expired && _code.trim().isNotEmpty;

  void updateCode(String value) {
    _code = value;
    if (_error != null) _error = null;
    _notify();
  }

  void toggleRecoveryCode() {
    _useRecoveryCode = !_useRecoveryCode;
    _code = '';
    _error = null;
    _notify();
  }

  /// On success the session flips and the router leaves this screen.
  Future<void> submit() async {
    if (!canSubmit) return;
    final code = _useRecoveryCode ? _code.trim() : _code.replaceAll(' ', '');
    if (!_useRecoveryCode && !_authenticatorCode.hasMatch(code)) {
      _error = 'Enter the 6-digit code from your authenticator app.';
      _notify();
      return;
    }

    _isLoading = true;
    _error = null;
    _notify();

    final result = await _verifyMfa(
      challengeToken: _challenge.challengeToken,
      code: code,
      rememberMe: _challenge.rememberMe,
    );
    if (_disposed) return;
    _isLoading = false;

    switch (result) {
      case Success(:final data):
        _notify();
        _session.setAuthenticated(data);
      case Error(:final failure):
        _error = failure.message;
        _expired = failure.code == ApiErrorCodes.mfaChallengeExpired;
        _notify();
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
