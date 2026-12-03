abstract final class ApiHeaders {
  static const String authorization = 'Authorization';
  static const String client = 'X-FinanceBee-Client';
  static const String clientMobile = 'mobile';

  /// Renewed JWT returned by SSO (and relayed by Receipts) on sliding renewal.
  static const String accessToken = 'X-Access-Token';

  /// Selected company for multi-workspace receipts (`GET /api/workspaces`).
  static const String workspaceId = 'X-Workspace-Id';

  static String bearer(String token) => 'Bearer $token';

  static const String cookie = 'Cookie';

  /// The SSO session cookie the website shares across `*.financebee.co.uk`.
  static String ssoSessionCookie(String token) => 'token=$token';

  /// Headers that make login/refresh return the JWT in the JSON body.
  static const Map<String, String> mobileClient = {client: clientMobile};
}

/// Keys stored in `RequestOptions.extra` to control auth behaviour per call.
abstract final class RequestFlags {
  /// Do not attach the stored Bearer token (login, refresh).
  static const String skipAuth = 'fb_skip_auth';

  /// Do not attempt refresh-and-retry on 401 (logout).
  static const String skipRefresh = 'fb_skip_refresh';

  /// Set on the single retry after a refresh, preventing loops.
  static const String retried = 'fb_retried';

  /// Also send the SSO JWT as the `token` cookie, as the browser does.
  /// Receipts forwards that cookie to FinanceBee Accounts (ClickEntry) and
  /// rejects Bearer-only calls as a "local-only login".
  static const String sessionCookie = 'fb_session_cookie';

  /// Token that was attached when the request was sent.
  static const String sentToken = 'fb_sent_token';

  /// Do not attach `X-Workspace-Id` (listing workspaces itself).
  static const String skipWorkspace = 'fb_skip_workspace';
}
