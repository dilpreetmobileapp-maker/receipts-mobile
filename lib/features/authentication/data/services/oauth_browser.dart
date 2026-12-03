import 'package:flutter/services.dart';
import 'package:flutter_web_auth_2/flutter_web_auth_2.dart';

/// Thrown when the user closes the sign-in browser before finishing.
class OAuthCancelled implements Exception {
  const OAuthCancelled();
}

/// Runs a provider sign-in in the system browser (Chrome Custom Tabs /
/// ASWebAuthenticationSession) and returns the app callback URL.
abstract interface class OAuthBrowser {
  /// Completes with the URL SSO redirected to on [callbackScheme].
  /// Throws [OAuthCancelled] when the user dismisses the browser.
  Future<Uri> authenticate(Uri url, {required String callbackScheme});
}

class SystemOAuthBrowser implements OAuthBrowser {
  const SystemOAuthBrowser();

  @override
  Future<Uri> authenticate(Uri url, {required String callbackScheme}) async {
    try {
      final result = await FlutterWebAuth2.authenticate(
        url: url.toString(),
        callbackUrlScheme: callbackScheme,
      );
      return Uri.parse(result);
    } on PlatformException catch (e) {
      if (e.code == 'CANCELED') throw const OAuthCancelled();
      rethrow;
    }
  }
}
