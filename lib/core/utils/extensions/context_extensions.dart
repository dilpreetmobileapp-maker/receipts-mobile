import 'package:flutter/material.dart';

import '../responsive.dart';

extension BuildContextX on BuildContext {
  ThemeData get theme => Theme.of(this);

  TextTheme get textTheme => theme.textTheme;

  ColorScheme get colorScheme => theme.colorScheme;

  MediaQueryData get mediaQuery => MediaQuery.of(this);

  bool get isKeyboardVisible => Responsive.isKeyboardVisible(this);

  void hideKeyboard() => FocusScope.of(this).unfocus();

  ScaffoldMessengerState get messenger => ScaffoldMessenger.of(this);

  void showSnack(String message, {bool isError = false}) {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          backgroundColor: isError ? colorScheme.error : null,
        ),
      );
  }
}
