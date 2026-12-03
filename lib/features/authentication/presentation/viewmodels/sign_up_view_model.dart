import 'package:flutter/foundation.dart';

import '../../../../core/utils/validators.dart';
import '../../domain/usecases/sign_up_usecase.dart';
import '../models/auth_tab.dart';

enum SignUpStatus { idle, loading, success, error }

/// Presentation state for the Create Account screen (MVVM).
class SignUpViewModel extends ChangeNotifier {
  SignUpViewModel({required SignUpUseCase signUpUseCase})
      : _signUpUseCase = signUpUseCase;

  final SignUpUseCase _signUpUseCase;

  final AuthTab activeTab = AuthTab.createAccount;
  SignUpStatus _status = SignUpStatus.idle;
  String _fullName = '';
  String _email = '';
  String _password = '';
  String _confirmPassword = '';
  String? _fullNameError;
  String? _emailError;
  String? _passwordError;
  String? _confirmPasswordError;
  String? _formError;
  String? _registeredEmail;

  SignUpStatus get status => _status;
  String get fullName => _fullName;
  String get email => _email;
  String get password => _password;
  String get confirmPassword => _confirmPassword;
  String? get fullNameError => _fullNameError;
  String? get emailError => _emailError;
  String? get passwordError => _passwordError;
  String? get confirmPasswordError => _confirmPasswordError;
  String? get formError => _formError;

  /// Email of the account just created; set once [submit] succeeds.
  String? get registeredEmail => _registeredEmail;
  bool get isLoading => _status == SignUpStatus.loading;
  bool get canSubmit => !isLoading;

  void updateFullName(String value) {
    _fullName = value;
    if (_fullNameError != null) {
      _fullNameError = null;
      notifyListeners();
    }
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

  void updateConfirmPassword(String value) {
    _confirmPassword = value;
    if (_confirmPasswordError != null) {
      _confirmPasswordError = null;
      notifyListeners();
    }
  }

  bool validate() {
    _fullNameError = Validators.fullName(_fullName);
    _emailError = Validators.email(_email);
    _passwordError = Validators.strongPassword(_password);
    _confirmPasswordError =
        Validators.confirmPassword(_confirmPassword, _password);
    _formError = null;
    notifyListeners();
    return _fullNameError == null &&
        _emailError == null &&
        _passwordError == null &&
        _confirmPasswordError == null;
  }

  Future<bool> submit() async {
    if (!validate()) return false;

    _status = SignUpStatus.loading;
    _formError = null;
    notifyListeners();

    final email = _email.trim();
    final result = await _signUpUseCase(
      fullName: _fullName.trim(),
      email: email,
      password: _password,
    );

    return result.when(
      success: (_) {
        _registeredEmail = email;
        _status = SignUpStatus.success;
        notifyListeners();
        return true;
      },
      onFailure: (failure) {
        _formError = failure.message;
        _status = SignUpStatus.error;
        notifyListeners();
        return false;
      },
    );
  }

  void clearFormError() {
    if (_formError == null) return;
    _formError = null;
    if (_status == SignUpStatus.error) {
      _status = SignUpStatus.idle;
    }
    notifyListeners();
  }
}
