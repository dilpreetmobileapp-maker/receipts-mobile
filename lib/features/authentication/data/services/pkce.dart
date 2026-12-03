import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';

/// PKCE (RFC 7636, S256) pair for one social sign-in attempt. Keep the
/// verifier in memory only and drop it once the code is redeemed.
class PkcePair {
  const PkcePair._(this.verifier, this.challenge);

  factory PkcePair.generate([Random? random]) {
    final rng = random ?? Random.secure();
    final verifier = String.fromCharCodes(
      List.generate(
        _verifierLength,
        (_) => _alphabet.codeUnitAt(rng.nextInt(_alphabet.length)),
      ),
    );
    return PkcePair._(verifier, challengeFor(verifier));
  }

  static const int _verifierLength = 64;
  static const String _alphabet =
      'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~';

  final String verifier;

  /// `base64url(sha256(verifier))` without `=` padding (43 characters).
  final String challenge;

  static String challengeFor(String verifier) => base64Url
      .encode(sha256.convert(ascii.encode(verifier)).bytes)
      .replaceAll('=', '');
}
