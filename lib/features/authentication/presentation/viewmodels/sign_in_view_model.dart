import 'package:flutter/foundation.dart';

import '../../../../core/common/result.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/utils/validators.dart';
import '../../domain/entities/auth_user.dart';
import '../../domain/usecases/sign_in_usecase.dart';
import '../../domain/usecases/sign_up_usecase.dart';
import '../models/auth_tab.dart';
import '../session/session_controller.dart';

enum SignInStatus { idle, loading, success, error }

/// Presentation state for the Sign In screen (MVVM).
class SignInViewModel extends ChangeNotifier {
  SignInViewModel({
    required SignInUseCase signInUseCase,
    required ResendActivationUseCase resendActivation,
    required SessionController session,
  })  : _signInUseCase = signInUseCase,
        _resendActivation = resendActivation,
        _session = session;

  final SignInUseCase _signInUseCase;
  final ResendActivationUseCase _resendActivation;
  final SessionController _session;

  final AuthTab activeTab = AuthTab.signIn;
  SignInStatus _status = SignInStatus.idle;
  String _email = '';
  String _password = '';
  bool _rememberMe = true;
  String? _emailError;
  String? _passwordError;
  String? _formError;
  String? _formErrorCode;
  String? _notice;
  bool _isResending = false;
  AuthUser? _user;
  MfaRequiredFailure? _pendingMfa;

  SignInStatus get status => _status;
  String get email => _email;
  String get password => _password;
  bool get rememberMe => _rememberMe;
  String? get emailError => _emailError;
  String? get passwordError => _passwordError;
  String? get formError => _formError;

  /// Positive banner, e.g. after creating an account.
  String? get notice => _notice;

  /// The last sign-in failed because the inbox is not confirmed yet.
  bool get canResendActivation =>
      _formErrorCode == ApiErrorCodes.emailNotVerified;
  bool get isResending => _isResending;
  AuthUser? get user => _user;
  bool get isLoading => _status == SignInStatus.loading;
  bool get canSubmit => !isLoading;

  /// The challenge from the last [submit] when two-step verification is on.
  /// Returned once.
  MfaRequiredFailure? takeMfaChallenge() {
    final challenge = _pendingMfa;
    _pendingMfa = null;
    return challenge;
  }

  void updateEmail(String value) {
    _email = value;
    if (_emailError != null) {
      _emailError = null;
      notifyListeners();
    }
  }

  void updatePassword(String value) {
    _password = value;
    if (_passwordError != null) {
      _passwordError = null;
      notifyListeners();
    }
  }

  /// Prefills [email] for an account that was just created. Call before the
  /// screen's first build; it does not notify.
  void showAccountCreated(String email) {
    _email = email;
    _notice = 'Account created! We sent an activation link to $email. '
        'Open it to verify your email, then sign in here.';
  }

  /// Returns the message to show.
  Future<String> resendActivation() async {
    final email = _email.trim();
    if (_isResending || email.isEmpty) return 'Enter your email first.';
    _isResending = true;
    notifyListeners();
    final result = await _resendActivation(email);
    _isResending = false;
    notifyListeners();
    return switch (result) {
      Success() =>
        'Activation email sent to $email. Check your inbox and spam folder.',
      Error(:final failure) => failure.message,
    };
  }

  void toggleRememberMe({bool? value}) {
    _rememberMe = value ?? !_rememberMe;
    notifyListeners();
  }

  bool validate() {
    _emailError = Validators.email(_email);
    _passwordError = Validators.password(_password);
    _formError = null;
    notifyListeners();
    return _emailError == null && _passwordError == null;
  }

  Future<bool> submit() async {
    if (!validate()) return false;

    _status = SignInStatus.loading;
    _formError = null;
    _formErrorCode = null;
    _notice = null;
    notifyListeners();

    final result = await _signInUseCase(
      email: _email.trim(),
      password: _password,
      rememberMe: _rememberMe,
    );

    return result.when(
      success: (user) {
        _user = user;
        _status = SignInStatus.success;
        notifyListeners();
        _session.setAuthenticated(user);
        return true;
      },
      onFailure: (failure) {
        if (failure is MfaRequiredFailure) {
          _pendingMfa = failure;
          _status = SignInStatus.idle;
          notifyListeners();
          return false;
        }
        _formError = failure.message;
        _formErrorCode = failure.code;
        _status = SignInStatus.error;
        notifyListeners();
        return false;
      },
    );
  }

  void clearFormError() {
    if (_formError == null) return;
    _formError = null;
    _formErrorCode = null;
    if (_status == SignInStatus.error) {
      _status = SignInStatus.idle;
    }
    notifyListeners();
  }

  void resetStatus() {
    _status = SignInStatus.idle;
    notifyListeners();
  }
}
