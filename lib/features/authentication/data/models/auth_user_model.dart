import '../../../../core/utils/extensions/json_extensions.dart';
import '../../../../shared/domain/entitlements.dart';
import '../../../../shared/domain/user_role.dart';
import '../../domain/entities/auth_user.dart';

/// Body of SSO `GET /auth/me` and `GET /auth/verify` (verify omits
/// `plan_status`, `is_password_set` and `early_access`).
class SsoUserModel {
  const SsoUserModel(this._json);

  factory SsoUserModel.fromJson(Object? body) => SsoUserModel(asJsonMap(body));

  final JsonMap _json;

  AuthUser toEntity() {
    return AuthUser(
      id: _json.requireId('user_id'),
      email: _json.requireString('email'),
      fullName: _json.optString('full_name'),
      plan: _json.optString('plan'),
      planName: _json.optString('plan_name'),
      planStatus: _json.optString('plan_status'),
      planExpiresAt: _json.optDateTime('plan_expires_at'),
      role: UserRole.fromApi(_json.optString('role')),
      planDegraded: _json.optBool('plan_degraded'),
      isPasswordSet: _json.optBool('is_password_set', fallback: true),
      entitlements: Entitlements.fromJson(_json.optMap('entitlements')),
      earlyAccess: (_json['early_access'] as List?)
              ?.map((e) => e.toString())
              .toList(growable: false) ??
          const [],
    );
  }
}

/// Body of `POST /auth/login`, `POST /auth/oauth/mobile/token` and
/// `POST /auth/mfa/verify` for mobile clients: a session token, or an MFA
/// challenge when two-step verification is on.
class LoginResponseModel {
  const LoginResponseModel({this.accessToken, this.challengeToken});

  factory LoginResponseModel.fromJson(Object? body) {
    final json = asJsonMap(body);
    if (json.optBool('mfa_required')) {
      return LoginResponseModel(
        challengeToken: json.requireString('challenge_token'),
      );
    }
    return LoginResponseModel(
      accessToken: TokenResponseModel.fromJson(json).accessToken,
    );
  }

  final String? accessToken;
  final String? challengeToken;
}

/// Body of `POST /auth/refresh` (and a signed-in login) for mobile clients.
class TokenResponseModel {
  const TokenResponseModel({
    required this.accessToken,
    required this.tokenType,
    required this.expiresIn,
  });

  factory TokenResponseModel.fromJson(Object? body) {
    final json = asJsonMap(body);
    return TokenResponseModel(
      accessToken: json.requireString('access_token'),
      tokenType: json.optString('token_type') ?? 'bearer',
      expiresIn: Duration(seconds: json.optInt('expires_in') ?? 0),
    );
  }

  final String accessToken;
  final String tokenType;
  final Duration expiresIn;
}
