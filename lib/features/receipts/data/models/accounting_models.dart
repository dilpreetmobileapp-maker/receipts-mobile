import '../../../../core/utils/extensions/json_extensions.dart';
import '../../domain/entities/accounting_connection.dart';

abstract final class AccountingModels {
  static AccountingConnection connectionFromJson(Object? body) {
    final json = asJsonMap(body);
    return AccountingConnection(
      connected: json.optBool('connected'),
      needsReconnect: json.optBool('needs_reconnect'),
      transient: json.optBool('transient'),
      system: AccountingSystem.fromApi(json.optString('provider')),
      companyName: _name(json.optString('company_name')),
      message: json.optString('message'),
      redirect: json.optString('redirect'),
      autoPushEnabled: json.optBool('auto_push_enabled'),
      processBacklogEnabled: json.optBool('process_backlog_enabled'),
    );
  }

  /// Same merge as the website's `getXeroStatus()`:
  /// `/accounting/status` decides connected + provider, `/xero/status` gives
  /// the Xero tenant, and `/qbo/status` or `/clickentry/status` override the
  /// company name, auto-push and backlog flags for those providers.
  static AccountingConnection detailedStatusFromJson({
    required Object? accountingStatus,
    required Object? xeroStatus,
    Object? providerStatus,
  }) {
    final accounting = _orEmpty(accountingStatus);
    final xero = _orEmpty(xeroStatus);
    final provider = _orEmpty(providerStatus);
    final system = AccountingSystem.fromApi(accounting.optString('provider'));
    final connected = accounting.optBool('connected');
    final company = _name(
      accounting.optString('company_name') ?? accounting.optString('tenant_name'),
    );
    bool flag(String key) =>
        _optFlag(provider, key) ?? accounting.optBool(key);

    final String? resolvedCompany = !connected
        ? company
        : switch (system) {
            AccountingSystem.xero =>
              _name(xero.optString('tenant_name')) ?? company,
            AccountingSystem.quickBooks || AccountingSystem.financeBeeAccounts =>
              _name(provider.optString('company_name')) ?? company,
            null => company,
          };
    final usesProviderFlags = connected &&
        (system == AccountingSystem.quickBooks ||
            system == AccountingSystem.financeBeeAccounts);

    return AccountingConnection(
      connected: connected,
      needsReconnect: accounting.optBool('needs_reconnect'),
      system: system,
      companyName: resolvedCompany,
      message: accounting.optString('message'),
      autoPushEnabled: usesProviderFlags
          ? flag('auto_push_enabled')
          : accounting.optBool('auto_push_enabled'),
      processBacklogEnabled: usesProviderFlags
          ? flag('process_backlog_enabled')
          : accounting.optBool('process_backlog_enabled'),
    );
  }

  /// Provider flags, with `/accounting/status` overriding `/xero/status`
  /// exactly like the website merges them.
  static ({bool quickBooks, bool financeBeeAccounts}) availabilityFromJson({
    required Object? accountingStatus,
    required Object? xeroStatus,
  }) {
    final merged = {..._orEmpty(xeroStatus), ..._orEmpty(accountingStatus)};
    return (
      quickBooks: merged.optBool('quickbooks_enabled'),
      financeBeeAccounts: merged.optBool('clickentry_enabled'),
    );
  }

  /// Organisations the user administers (`is_admin` may be omitted).
  static List<ClickEntryOrganisation> organisationsFromJson(Object? body) {
    return asJsonMap(body)
        .optMapList('organisations')
        .where((org) => org['is_admin'] != false && org['id'] != null)
        .map(
          (org) => ClickEntryOrganisation(
            id: org['id'].toString(),
            name: org.optString('name') ?? 'Organisation ${org['id']}',
          ),
        )
        .toList(growable: false);
  }

  /// OAuth consent URL from `/api/xero/connect` or `/api/qbo/connect`.
  static String? authorizationUrl(Object? body) {
    if (body is! Map) return null;
    final url = body['url'];
    return url is String && url.isNotEmpty ? url : null;
  }

  /// Status calls are optional; a failed or odd body counts as empty.
  static JsonMap _orEmpty(Object? body) => body is Map ? asJsonMap(body) : {};

  static String? _name(String? value) {
    final trimmed = value?.trim();
    return trimmed == null || trimmed.isEmpty ? null : trimmed;
  }

  /// Only an explicit boolean overrides (website uses `??`).
  static bool? _optFlag(JsonMap json, String key) {
    final value = json[key];
    return value is bool ? value : null;
  }
}
