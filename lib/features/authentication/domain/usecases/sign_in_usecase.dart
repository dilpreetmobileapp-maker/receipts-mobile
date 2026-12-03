import '../../../../core/common/result.dart';
import '../entities/auth_user.dart';
import '../entities/social_provider.dart';
import '../repositories/auth_repository.dart';

class SignInUseCase {
  const SignInUseCase(this._repository);

  final AuthRepository _repository;

  Future<Result<AuthUser>> call({
    required String email,
    required String password,
    bool rememberMe = true,
  }) {
    return _repository.signIn(
      email: email,
      password: password,
      rememberMe: rememberMe,
    );
  }
}

class VerifyMfaUseCase {
  const VerifyMfaUseCase(this._repository);

  final AuthRepository _repository;

  Future<Result<AuthUser>> call({
    required String challengeToken,
    required String code,
    bool rememberMe = true,
  }) {
    return _repository.verifyMfa(
      challengeToken: challengeToken,
      code: code,
      rememberMe: rememberMe,
    );
  }
}

class SocialSignInUseCase {
  const SocialSignInUseCase(this._repository);

  final AuthRepository _repository;

  Future<Result<AuthUser>> call(SocialProvider provider) =>
      _repository.signInWithProvider(provider);
}
