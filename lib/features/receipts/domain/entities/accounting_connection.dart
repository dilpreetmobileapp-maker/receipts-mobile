enum AccountingSystem {
  xero('xero', 'Xero'),
  quickBooks('quickbooks', 'QuickBooks Online'),
  financeBeeAccounts('clickentry', 'FinanceBee Accounts');

  const AccountingSystem(this.apiValue, this.label);

  final String apiValue;
  final String label;

  static AccountingSystem? fromApi(String? value) {
    final normalised = value?.trim().toLowerCase();
    for (final system in values) {
      if (system.apiValue == normalised) return system;
    }
    return null;
  }
}

/// `GET /api/accounting/connection-health`, or the detailed status built from
/// `/accounting/status` + `/xero/status` + `/qbo/status` | `/clickentry/status`.
class AccountingConnection {
  const AccountingConnection({
    required this.connected,
    this.needsReconnect = false,
    this.transient = false,
    this.system,
    this.companyName,
    this.message,
    this.redirect,
    this.autoPushEnabled = false,
    this.processBacklogEnabled = false,
  });

  final bool connected;
  final bool needsReconnect;

  /// A temporary provider error; do not treat it as disconnected.
  final bool transient;
  final AccountingSystem? system;
  final String? companyName;
  final String? message;

  /// Where the server wants a disconnected user: `onboarding` or `settings`.
  final String? redirect;
  final bool autoPushEnabled;
  final bool processBacklogEnabled;

  String get providerLabel => system?.label ?? 'Accounting';

  /// Health check says the workspace lost its provider: show the cards again.
  bool get requestsOnboarding =>
      !connected && !transient && redirect == 'onboarding';

  /// Health result enriched with the provider's own status, like the website
  /// dashboard header (organisation name, auto-push, backlog).
  AccountingConnection withDetails(AccountingConnection details) {
    if (!connected || !details.connected) return this;
    return AccountingConnection(
      connected: connected,
      needsReconnect: needsReconnect,
      transient: transient,
      system: system ?? details.system,
      companyName: details.companyName ?? companyName,
      message: message,
      redirect: redirect,
      autoPushEnabled: details.autoPushEnabled,
      processBacklogEnabled: details.processBacklogEnabled,
    );
  }

  /// Website gate: anything but connected / needs-reconnect goes to onboarding,
  /// where the workspace is checked again before the providers are shown.
  bool get needsOnboarding => !connected && !needsReconnect;
}

/// State behind "Choose your accounting software".
class AccountingOnboarding {
  const AccountingOnboarding({
    required this.workspace,
    this.quickBooksEnabled = false,
    this.financeBeeAccountsEnabled = false,
  });

  /// `GET /api/accounting/workspace`.
  final AccountingConnection workspace;

  /// Feature flags from `/api/accounting/status` and `/api/xero/status`.
  final bool quickBooksEnabled;
  final bool financeBeeAccountsEnabled;

  /// Xero is always offered; the others show "Coming soon" until enabled.
  bool isAvailable(AccountingSystem system) => switch (system) {
        AccountingSystem.xero => true,
        AccountingSystem.quickBooks => quickBooksEnabled,
        AccountingSystem.financeBeeAccounts => financeBeeAccountsEnabled,
      };
}

class ClickEntryOrganisation {
  const ClickEntryOrganisation({required this.id, required this.name});

  final String id;
  final String name;
}

/// Next step after starting a connection.
sealed class AccountingConnectResult {
  const AccountingConnectResult();
}

/// Continue the OAuth consent in the browser.
final class AuthorizeInBrowser extends AccountingConnectResult {
  const AuthorizeInBrowser(this.url);

  final String url;
}

final class AccountingConnected extends AccountingConnectResult {
  const AccountingConnected();
}

/// The user administers several FinanceBee Accounts organisations.
final class ChooseOrganisation extends AccountingConnectResult {
  const ChooseOrganisation(this.organisations);

  final List<ClickEntryOrganisation> organisations;
}
