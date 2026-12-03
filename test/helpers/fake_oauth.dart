import 'dart:convert';

import 'package:finance_bee/features/authentication/data/services/oauth_browser.dart';

const oauthCallback = 'financebee://auth/callback';

/// Provider URL whose OAuth `state` JWT carries [next], as SSO signs it.
String authUrlWithNext(String next) {
  String part(Object json) =>
      base64Url.encode(utf8.encode(jsonEncode(json))).replaceAll('=', '');
  final state = '${part({'alg': 'HS256'})}.${part({
        'provider': 'google',
        'next': next,
      })}.sig';
  return Uri.https('accounts.google.com', '/o/oauth2/v2/auth', {
    'client_id': 'abc',
    'state': state,
  }).toString();
}

/// Stands in for the system browser; [respond] plays the user + SSO.
class FakeOAuthBrowser implements OAuthBrowser {
  FakeOAuthBrowser(this.respond);

  final Future<Uri> Function(Uri url) respond;
  final List<Uri> opened = [];
  String? scheme;

  @override
  Future<Uri> authenticate(Uri url, {required String callbackScheme}) {
    opened.add(url);
    scheme = callbackScheme;
    return respond(url);
  }
}
