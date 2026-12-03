import '../constants/validation_constants.dart';

/// Pure validation helpers used by ViewModels (no Flutter dependencies).
abstract final class Validators {
  static String? email(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return ValidationConstants.emailRequired;
    }
    if (trimmed.length > ValidationConstants.maxEmailLength ||
        !ValidationConstants.emailPattern.hasMatch(trimmed)) {
      return ValidationConstants.emailInvalid;
    }
    return null;
  }

  static String? password(String? value) {
    final text = value ?? '';
    if (text.isEmpty) {
      return ValidationConstants.passwordRequired;
    }
    if (text.length < ValidationConstants.minPasswordLength) {
      return ValidationConstants.passwordTooShort;
    }
    return null;
  }

  /// Sign-up password: min length + 1 uppercase + 1 number.
  static String? strongPassword(String? value) {
    final basic = password(value);
    if (basic != null) return basic;

    final text = value ?? '';
    if (!ValidationConstants.uppercasePattern.hasMatch(text) ||
        !ValidationConstants.digitPattern.hasMatch(text)) {
      return ValidationConstants.passwordComplexity;
    }
    return null;
  }

  static String? confirmPassword(String? value, String password) {
    final text = value ?? '';
    if (text.isEmpty) {
      return ValidationConstants.confirmPasswordRequired;
    }
    if (text != password) {
      return ValidationConstants.passwordsDoNotMatch;
    }
    return null;
  }

  static String? fullName(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return ValidationConstants.fullNameRequired;
    }
    if (trimmed.length < ValidationConstants.minFullNameLength) {
      return ValidationConstants.fullNameTooShort;
    }
    return null;
  }
}
