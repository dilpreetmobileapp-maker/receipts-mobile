import 'package:flutter/material.dart';

/// Centralized color tokens for FinanceBee (navy chrome + bee accent).
///
/// Light values are fully defined. Dark counterparts are scaffolded so a
/// future dark theme can be wired without rewriting screens.
abstract final class AppColors {
  // Brand
  static const Color navy = Color(0xFF003566);
  static const Color navyDeep = Color(0xFF00243F);
  static const Color primary = Color(0xFFF5B700);
  static const Color primaryPressed = Color(0xFFE2A400);
  static const Color primaryMuted = Color(0xFFFDF4E2);
  static const Color secondary = navy;

  /// Wordmark colours: "Finance" + "Bee".
  static const Color wordmarkInk = Color(0xFF02417B);
  static const Color wordmarkBee = Color(0xFFFEAE03);

  /// Navy gradient used by the splash, auth hero and app cards.
  static const LinearGradient chrome = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [navy, navyDeep],
  );

  /// Text on the navy chrome.
  static const Color onChromeMuted = Color(0xFFB9CBE0);
  static const Color onChromeSubtle = Color(0xFF93AAC4);

  // Accent (links, focus, primary actions inside the app)
  static const Color accent = Color(0xFF0F6FB8);
  static const Color accentPressed = Color(0xFF0B5A96);
  static const Color accentSoft = Color(0xFFE9F2FA);
  static const Color accentBorder = Color(0xFFC7DDF0);

  // Home / module accents
  static const Color launch = accent;
  static const Color launchPressed = accentPressed;
  static const Color statusActive = Color(0xFF2F6F52);
  static const Color featureOrange = primary;
  static const Color featureOrangeBorder = Color(0xFFF0CF8E);

  // Integrations
  static const Color xero = Color(0xFF13B5EA);
  static const Color quickBooks = Color(0xFF2CA01C);
  static const Color quickBooksSoft = Color(0xFFE7F2EC);
  static const Color financeBeeAccounts = navy;

  // Surfaces
  static const Color background = Color(0xFFEEF2F6);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceMuted = Color(0xFFF6F8FA);

  // Text
  static const Color textPrimary = Color(0xFF12253C);
  static const Color textSecondary = Color(0xFF4A5D75);
  static const Color textTertiary = Color(0xFF6B7F95);
  static const Color textOnPrimary = navy;
  static const Color textLink = accent;

  // Borders & dividers
  static const Color border = Color(0xFFDCE3EB);
  static const Color borderStrong = Color(0xFFC2CDDA);
  static const Color borderFocused = accent;
  static const Color divider = Color(0xFFE8EDF3);

  // Feedback
  static const Color error = Color(0xFFC62828);
  static const Color errorSurface = Color(0xFFFDECEC);
  static const Color success = Color(0xFF2F6F52);
  static const Color successSurface = Color(0xFFE7F2EC);
  static const Color successBorder = Color(0xFFC9E2D3);
  static const Color warning = Color(0xFFB26A00);
  static const Color warningSurface = Color(0xFFFDF4E2);
  static const Color warningBorder = Color(0xFFF0CF8E);
  static const Color builtInInk = Color(0xFF8A4B00);

  // Interactive
  static const Color disabled = Color(0xFFD5DDE6);
  static const Color disabledText = Color(0xFF8A9BAE);
  static const Color checkbox = accent;
  static const Color iconMuted = textTertiary;

  // Scrim / overlays
  static const Color scrim = Color(0x66000000);

  // Dark theme scaffolding (unused until dark mode ships)
  static const Color darkBackground = Color(0xFF0B1726);
  static const Color darkSurface = Color(0xFF12253C);
  static const Color darkTextPrimary = Color(0xFFF3F6F9);
  static const Color darkTextSecondary = Color(0xFF93AAC4);
  static const Color darkBorder = Color(0xFF2A3E56);
}
