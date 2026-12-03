import '../../../../core/common/result.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../../core/errors/failure_mapper.dart';
import '../../../../core/errors/failures.dart';
import '../../domain/entities/accounting_connection.dart';
import '../../domain/repositories/accounting_repository.dart';
import '../datasources/accounting_remote_datasource.dart';

class AccountingRepositoryImpl implements AccountingRepository {
  const AccountingRepositoryImpl(this._remote);

  final AccountingRemoteDataSource _remote;

  static const String _noOrganisation =
      'Create a FinanceBee Accounts organisation first, then come back to link it.';

  @override
  Future<Result<AccountingConnection>> checkConnection() =>
      guardResult(_remote.connectionHealth);

  @override
  Future<Result<AccountingConnection>> getStatus() =>
      guardResult(_remote.detailedStatus);

  @override
  Future<Result<AccountingOnboarding>> loadOnboarding() {
    return guardResult(() async {
      final workspace = await _remote.workspace();
      if (workspace.connected) {
        return AccountingOnboarding(workspace: workspace);
      }
      final availability = await _remote.providerAvailability();
      return AccountingOnboarding(
        workspace: workspace,
        quickBooksEnabled: availability.quickBooks,
        financeBeeAccountsEnabled: availability.financeBeeAccounts,
      );
    });
  }

  @override
  Future<Result<AccountingConnectResult>> connect(
    AccountingSystem system, {
    bool processBacklog = false,
  }) {
    return guardResult(() async {
      await _remote.selectProvider(system);

      if (system != AccountingSystem.financeBeeAccounts) {
        final url = await _remote.authorizationUrl(
          system,
          processBacklog: processBacklog,
        );
        return AuthorizeInBrowser(url);
      }

      final organisations = await _remote.clickEntryOrganisations();
      if (organisations.isEmpty) {
        throw const ValidationFailure(
          _noOrganisation,
          code: ApiErrorCodes.noOrganisation,
        );
      }
      if (organisations.length > 1) return ChooseOrganisation(organisations);

      await _remote.linkClickEntry(
        organisations.single.id,
        processBacklog: processBacklog,
      );
      return const AccountingConnected();
    });
  }

  @override
  Future<Result<AccountingConnectResult>> linkOrganisation(
    String organisationId, {
    bool processBacklog = false,
  }) {
    return guardResult(() async {
      await _remote.linkClickEntry(organisationId, processBacklog: processBacklog);
      return const AccountingConnected();
    });
  }
}
