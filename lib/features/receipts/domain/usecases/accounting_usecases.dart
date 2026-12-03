import '../../../../core/common/result.dart';
import '../entities/accounting_connection.dart';
import '../repositories/accounting_repository.dart';

class CheckAccountingConnectionUseCase {
  const CheckAccountingConnectionUseCase(this._repository);

  final AccountingRepository _repository;

  Future<Result<AccountingConnection>> call() => _repository.checkConnection();
}

class GetAccountingStatusUseCase {
  const GetAccountingStatusUseCase(this._repository);

  final AccountingRepository _repository;

  Future<Result<AccountingConnection>> call() => _repository.getStatus();
}

class LoadAccountingOnboardingUseCase {
  const LoadAccountingOnboardingUseCase(this._repository);

  final AccountingRepository _repository;

  Future<Result<AccountingOnboarding>> call() => _repository.loadOnboarding();
}

class ConnectAccountingUseCase {
  const ConnectAccountingUseCase(this._repository);

  final AccountingRepository _repository;

  Future<Result<AccountingConnectResult>> call(
    AccountingSystem system, {
    bool processBacklog = false,
  }) =>
      _repository.connect(system, processBacklog: processBacklog);
}

class LinkOrganisationUseCase {
  const LinkOrganisationUseCase(this._repository);

  final AccountingRepository _repository;

  Future<Result<AccountingConnectResult>> call(String organisationId) =>
      _repository.linkOrganisation(organisationId);
}
