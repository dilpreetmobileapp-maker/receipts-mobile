import 'package:flutter/material.dart';

/// Centralized border radius tokens.
abstract final class AppRadius {
  static const double xs = 6;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 22;
  static const double pill = 999;

  static const BorderRadius textField = BorderRadius.all(Radius.circular(10));
  static const BorderRadius button = BorderRadius.all(Radius.circular(md));
  static const BorderRadius buttonCompact = BorderRadius.all(Radius.circular(10));
  static const BorderRadius card = BorderRadius.all(Radius.circular(lg));
  static const BorderRadius featureCard = BorderRadius.all(Radius.circular(18));
  static const BorderRadius featureAvatar = BorderRadius.all(Radius.circular(14));
  static const BorderRadius launchButton = BorderRadius.all(Radius.circular(md));
  static const BorderRadius dialog = BorderRadius.all(Radius.circular(lg));
  static const BorderRadius container = BorderRadius.all(Radius.circular(md));
  static const BorderRadius segmented = BorderRadius.all(Radius.circular(md));
  static const BorderRadius socialButton = BorderRadius.all(Radius.circular(md));
  static const BorderRadius iconButton = BorderRadius.all(Radius.circular(md));
  static const BorderRadius sheet = BorderRadius.vertical(
    top: Radius.circular(xl),
  );
}
