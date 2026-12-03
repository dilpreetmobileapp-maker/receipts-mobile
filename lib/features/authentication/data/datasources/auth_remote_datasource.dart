import 'package:dio/dio.dart';

import '../../../../core/network/api_endpoints.dart';
import '../../../../core/network/api_headers.dart';
import '../models/auth_user_model.dart';

/// FinanceBee SSO API (`https://auth.financebee.co.uk`).
abstract interface class AuthRemoteDataSource {
  Future<LoginResponseModel> login({
    required String email,
    required String password,
  });

  /// `POST /auth/mfa/verify` — second step after login or social sign-in.
  Future<LoginResponseModel> verifyMfa({
    required String challengeToken,
    required String code,
  });

  /// `POST /auth/register` — creates an unverified account and emails an
  /// activation link. No session is issued.
  Future<void> register({
    required String fullName,
    required String email,
    required String password,
  });

  Future<void> resendActivation(String email);

  /// `GET /auth/oauth/{provider}/start` — returns the provider `auth_url`.
  /// [codeChallenge] is the PKCE S256 challenge the app deep link requires.
  Future<String> oauthStart(
    String provider, {
    required String next,
    required String codeChallenge,
  });

  /// `POST /auth/oauth/mobile/token` — redeems the one-time deep-link code.
  Future<LoginResponseModel> oauthMobileToken({
    required String code,
    required String codeVerifier,
  });

  Future<SsoUserModel> me();

  Future<SsoUserModel> verify();

  /// Exchanges [currentToken] for a new one. The old token is revoked.
  Future<String> refresh(String currentToken);

  Future<void> logout();
}

class AuthRemoteDataSourceImpl implements AuthRemoteDataSource {
  const AuthRemoteDataSourceImpl(this._dio);

  final Dio _dio;

  @override
  Future<LoginResponseModel> login({
    required String email,
    required String password,
  }) async {
    final response = await _dio.post<dynamic>(
      SsoEndpoints.login,
      data: {'email': email, 'password': password},
      options: _publicJson,
    );
    return LoginResponseModel.fromJson(response.data);
  }

  @override
  Future<LoginResponseModel> verifyMfa({
    required String challengeToken,
    required String code,
  }) async {
    final response = await _dio.post<dynamic>(
      SsoEndpoints.mfaVerify,
      data: {'challenge_token': challengeToken, 'code': code},
      options: _publicJson,
    );
    return LoginResponseModel.fromJson(response.data);
  }

  @override
  Future<void> register({
    required String fullName,
    required String email,
    required String password,
  }) async {
    await _dio.post<dynamic>(
      SsoEndpoints.register,
      data: {'email': email, 'password': password, 'full_name': fullName},
      options: _publicJson,
    );
  }

  @override
  Future<void> resendActivation(String email) async {
    await _dio.post<dynamic>(
      SsoEndpoints.resendActivation,
      data: {'email': email},
      options: _publicJson,
    );
  }

  static final Options _publicJson = Options(
    contentType: Headers.jsonContentType,
    headers: ApiHeaders.mobileClient,
    extra: const {RequestFlags.skipAuth: true},
  );

  @override
  Future<LoginResponseModel> oauthMobileToken({
    required String code,
    required String codeVerifier,
  }) async {
    final response = await _dio.post<dynamic>(
      SsoEndpoints.oauthMobileToken,
      data: {'code': code, 'code_verifier': codeVerifier},
      options: _publicJson,
    );
    return LoginResponseModel.fromJson(response.data);
  }

  @override
  Future<String> oauthStart(
    String provider, {
    required String next,
    required String codeChallenge,
  }) async {
    final response = await _dio.get<dynamic>(
      SsoEndpoints.oauthStart(provider),
      queryParameters: {'next': next, 'code_challenge': codeChallenge},
      options: Options(
        headers: ApiHeaders.mobileClient,
        extra: const {RequestFlags.skipAuth: true},
      ),
    );
    final body = response.data;
    final url = body is Map ? body['auth_url'] : null;
    if (url is! String || url.isEmpty) {
      throw const FormatException('auth_url missing');
    }
    return url;
  }

  @override
  Future<SsoUserModel> me() async {
    final response = await _dio.get<dynamic>(SsoEndpoints.me);
    return SsoUserModel.fromJson(response.data);
  }

  @override
  Future<SsoUserModel> verify() async {
    final response = await _dio.get<dynamic>(SsoEndpoints.verify);
    return SsoUserModel.fromJson(response.data);
  }

  @override
  Future<String> refresh(String currentToken) async {
    final response = await _dio.post<dynamic>(
      SsoEndpoints.refresh,
      options: Options(
        headers: {
          ...ApiHeaders.mobileClient,
          ApiHeaders.authorization: ApiHeaders.bearer(currentToken),
        },
        extra: const {RequestFlags.skipAuth: true},
      ),
    );
    final headerToken = response.headers.value(ApiHeaders.accessToken);
    final body = response.data;
    final hasBodyToken = body is Map && body['access_token'] is String;
    if (!hasBodyToken && headerToken != null && headerToken.isNotEmpty) {
      return headerToken;
    }
    return TokenResponseModel.fromJson(body).accessToken;
  }

  @override
  Future<void> logout() async {
    await _dio.post<dynamic>(
      SsoEndpoints.logout,
      options: Options(extra: const {RequestFlags.skipRefresh: true}),
    );
  }
}
