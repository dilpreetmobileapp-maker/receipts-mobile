/// Validation-related constants (UI-only for now).
abstract final class ValidationConstants {
  static const int minPasswordLength = 8;
  static const int maxPasswordLength = 128;
  static const int maxEmailLength = 254;
  static const int minFullNameLength = 2;
  static const int maxFullNameLength = 80;

  static final RegExp emailPattern = RegExp(
    r'^[a-zA-Z0-9.!#$%&*+/=?^_`{|}~-]+@[a-zA-Z0-9](?:[a-zA-Z0-9-]{0,61}[a-zA-Z0-9])?(?:\.[a-zA-Z0-9](?:[a-zA-Z0-9-]{0,61}[a-zA-Z0-9])?)+$',
  );

  static final RegExp uppercasePattern = RegExp(r'[A-Z]');
  static final RegExp digitPattern = RegExp(r'[0-9]');

  static const String emailRequired = 'Email is required';
  static const String emailInvalid = 'Enter a valid email address';
  static const String passwordRequired = 'Password is required';
  static const String passwordTooShort =
      'Password must be at least $minPasswordLength characters';
  static const String passwordComplexity =
      'Password needs 1 uppercase letter and 1 number';
  static const String passwordHint =
      'Min 8 characters, 1 uppercase letter, 1 number.';
  static const String confirmPasswordRequired = 'Confirm your password';
  static const String passwordsDoNotMatch = 'Passwords do not match';
  static const String fullNameRequired = 'Full name is required';
  static const String fullNameTooShort =
      'Enter at least $minFullNameLength characters';
}
