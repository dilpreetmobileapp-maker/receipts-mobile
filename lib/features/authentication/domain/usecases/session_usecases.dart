import '../../../../core/common/result.dart';
import '../entities/auth_user.dart';
import '../repositories/auth_repository.dart';

class RestoreSessionUseCase {
  const RestoreSessionUseCase(this._repository);

  final AuthRepository _repository;

  Future<Result<AuthUser?>> call() => _repository.restoreSession();
}

class GetCurrentUserUseCase {
  const GetCurrentUserUseCase(this._repository);

  final AuthRepository _repository;

  Future<Result<AuthUser>> call() => _repository.getCurrentUser();
}

class SignOutUseCase {
  const SignOutUseCase(this._repository);

  final AuthRepository _repository;

  Future<Result<void>> call() => _repository.signOut();
}

class ClearSessionUseCase {
  const ClearSessionUseCase(this._repository);

  final AuthRepository _repository;

  Future<void> call() => _repository.clearLocalSession();
}
