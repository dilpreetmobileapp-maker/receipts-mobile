import 'package:flutter/material.dart';

import 'accounting_connection.dart';

enum ProviderBadgeKind { recommended, available, builtIn, comingSoon }

enum ProviderButtonStyle { primary, muted, outlined }

/// Accounting software option for Receipts integrations.
class AccountingProvider {
  const AccountingProvider({
    required this.system,
    required this.name,
    required this.description,
    required this.features,
    required this.buttonLabel,
    required this.badgeLabel,
    required this.badgeKind,
    required this.buttonStyle,
    required this.logoColor,
    required this.logo,
    this.highlighted = false,
  });

  final AccountingSystem system;
  final String name;
  final String description;
  final List<String> features;
  final String buttonLabel;
  final String badgeLabel;
  final ProviderBadgeKind badgeKind;
  final ProviderButtonStyle buttonStyle;
  final Color logoColor;
  final Widget logo;
  final bool highlighted;
}
