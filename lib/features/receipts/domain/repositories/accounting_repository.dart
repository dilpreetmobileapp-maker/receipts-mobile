import '../../../../core/common/result.dart';
import '../entities/accounting_connection.dart';

abstract interface class AccountingRepository {
  Future<Result<AccountingConnection>> checkConnection();

  /// Provider details (company name, auto-push, backlog) for the dashboard.
  Future<Result<AccountingConnection>> getStatus();

  /// Workspace state and which providers can be connected.
  Future<Result<AccountingOnboarding>> loadOnboarding();

  /// Selects [system] for the workspace and starts linking it.
  Future<Result<AccountingConnectResult>> connect(
    AccountingSystem system, {
    bool processBacklog = false,
  });

  /// Links a specific FinanceBee Accounts organisation.
  Future<Result<AccountingConnectResult>> linkOrganisation(
    String organisationId, {
    bool processBacklog = false,
  });
}
