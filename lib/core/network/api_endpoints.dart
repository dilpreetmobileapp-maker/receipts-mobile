/// SSO (session) endpoint paths, relative to `AppEnvironment.ssoBaseUrl`.
abstract final class SsoEndpoints {
  static const String login = '/auth/login';
  static const String register = '/auth/register';
  static const String resendActivation = '/auth/resend-activation';
  static const String me = '/auth/me';
  static const String verify = '/auth/verify';
  static const String refresh = '/auth/refresh';
  static const String logout = '/auth/logout';
  static const String mfaVerify = '/auth/mfa/verify';
  static const String oauthMobileToken = '/auth/oauth/mobile/token';

  static String oauthStart(String provider) =>
      '/auth/oauth/${Uri.encodeComponent(provider)}/start';
}

/// Receipts endpoint paths, relative to `AppEnvironment.receiptsBaseUrl`.
abstract final class ReceiptsEndpoints {
  static const String upload = '/api/upload';
  static const String batchStatus = '/api/receipts/batch-status';
  static const String me = '/api/me';
  static const String receipts = '/api/receipts';
  static const String stats = '/api/receipts/stats';
  static const String workspaces = '/api/workspaces';

  static String receipt(String id) => '/api/receipt/${Uri.encodeComponent(id)}';
  static String receiptFile(String id) => '${receipt(id)}/file';
  static String reExtract(String id) => '${receipt(id)}/re-extract';

  static const String connectionHealth = '/api/accounting/connection-health';
  static const String accountingWorkspace = '/api/accounting/workspace';
  static const String accountingStatus = '/api/accounting/status';
  static const String xeroStatus = '/api/xero/status';
  static const String quickBooksStatus = '/api/qbo/status';
  static const String clickEntryStatus = '/api/clickentry/status';
  static const String xeroConnect = '/api/xero/connect';
  static const String quickBooksConnect = '/api/qbo/connect';
  static const String clickEntryOrganisations =
      '/api/accounting/clickentry/organisations';
  static const String clickEntryLink = '/api/accounting/clickentry/link';
}
