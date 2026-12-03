import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'extensions/context_extensions.dart';

abstract final class ExternalLinks {
  static const String website = 'https://financebee.co.uk';

  /// FinanceBee Accounts (ClickEntry), where organisations are created.
  static const String financeBeeAccounts = 'https://clickentry.financebee.co.uk';

  /// Opens [url] in the system browser, showing a snack if that fails.
  static Future<void> open(BuildContext context, String url) async {
    final uri = Uri.tryParse(url);
    final opened = uri != null &&
        await launchUrl(uri, mode: LaunchMode.externalApplication)
            .catchError((Object _) => false);
    if (!opened && context.mounted) {
      context.showSnack('Could not open $url', isError: true);
    }
  }
}
