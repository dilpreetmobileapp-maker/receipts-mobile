import 'package:flutter/foundation.dart';

import '../../../../core/common/result.dart';
import '../../domain/entities/accounting_connection.dart';
import '../../domain/usecases/accounting_usecases.dart';

/// "Choose your accounting software": workspace check, then the connect flow.
class AccountingConnectViewModel extends ChangeNotifier {
  AccountingConnectViewModel({
    required LoadAccountingOnboardingUseCase loadOnboarding,
    required ConnectAccountingUseCase connect,
    required LinkOrganisationUseCase linkOrganisation,
    required CheckAccountingConnectionUseCase checkConnection,
  })  : _loadOnboarding = loadOnboarding,
        _connect = connect,
        _linkOrganisation = linkOrganisation,
        _checkConnection = checkConnection;

  final LoadAccountingOnboardingUseCase _loadOnboarding;
  final ConnectAccountingUseCase _connect;
  final LinkOrganisationUseCase _linkOrganisation;
  final CheckAccountingConnectionUseCase _checkConnection;

  bool _isChecking = true;
  String? _checkError;
  AccountingOnboarding? _onboarding;
  AccountingSystem? _busySystem;
  AccountingSystem? _awaitingAuthorization;
  bool _disposed = false;

  /// "Checking your account…" while the workspace is loaded.
  bool get isChecking => _isChecking;
  String? get checkError => _checkError;

  /// Provider whose request is in flight (shows a spinner on its button).
  AccountingSystem? get busySystem => _busySystem;
  bool get isBusy => _busySystem != null;

  /// Set while the user completes OAuth consent in the browser.
  bool get isAwaitingAuthorization => _awaitingAuthorization != null;

  /// Same rule as the website: unknown flags mean "Coming soon".
  bool isAvailable(AccountingSystem system) =>
      system == AccountingSystem.xero ||
      (_onboarding?.isAvailable(system) ?? false);

  /// Returns true when the workspace is already connected.
  Future<bool> init() async {
    _isChecking = true;
    _checkError = null;
    _notify();
    final result = await _loadOnboarding();
    if (_disposed) return false;
    _isChecking = false;
    var connected = false;
    switch (result) {
      case Success(:final data):
        _onboarding = data;
        connected = data.workspace.connected;
      case Error(:final failure):
        _checkError = failure.message;
    }
    _notify();
    return connected;
  }

  Future<Result<AccountingConnectResult>> connect(
    AccountingSystem system, {
    bool processBacklog = false,
  }) {
    return _run(
      system,
      () => _connect(system, processBacklog: processBacklog),
    );
  }

  Future<Result<AccountingConnectResult>> linkOrganisation(
    String organisationId,
  ) {
    return _run(
      AccountingSystem.financeBeeAccounts,
      () => _linkOrganisation(organisationId),
    );
  }

  /// Called when the app returns from the browser. True once connected.
  Future<bool> confirmAuthorization() async {
    if (_awaitingAuthorization == null) return false;
    final result = await _checkConnection();
    if (_disposed) return false;
    final connected = switch (result) {
      Success(:final data) => data.connected,
      Error() => false,
    };
    if (connected) {
      _awaitingAuthorization = null;
      _notify();
    }
    return connected;
  }

  Future<Result<AccountingConnectResult>> _run(
    AccountingSystem system,
    Future<Result<AccountingConnectResult>> Function() action,
  ) async {
    _busySystem = system;
    _notify();
    final result = await action();
    if (_disposed) return result;
    _busySystem = null;
    if (result case Success(data: AuthorizeInBrowser())) {
      _awaitingAuthorization = system;
    }
    _notify();
    return result;
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
