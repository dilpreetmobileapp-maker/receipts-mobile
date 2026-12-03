import 'package:dio/dio.dart';

import '../../../../core/errors/exceptions.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../../../core/network/api_headers.dart';
import '../../domain/entities/accounting_connection.dart';
import '../models/accounting_models.dart';

/// Accounting connection endpoints on the Receipts API.
abstract interface class AccountingRemoteDataSource {
  Future<AccountingConnection> connectionHealth();

  /// `GET /api/accounting/workspace`.
  Future<AccountingConnection> workspace();

  /// Which providers are enabled. Either status call may fail on its own.
  Future<({bool quickBooks, bool financeBeeAccounts})> providerAvailability();

  /// Website `getXeroStatus()`: `/accounting/status` + `/xero/status`, plus
  /// `/qbo/status` or `/clickentry/status` for a connected provider.
  Future<AccountingConnection> detailedStatus();

  /// `POST /api/accounting/workspace` — selects the provider.
  Future<void> selectProvider(AccountingSystem system);

  /// OAuth consent URL for Xero or QuickBooks.
  Future<String> authorizationUrl(
    AccountingSystem system, {
    required bool processBacklog,
  });

  Future<List<ClickEntryOrganisation>> clickEntryOrganisations();

  Future<void> linkClickEntry(
    String organisationId, {
    required bool processBacklog,
  });
}

class AccountingRemoteDataSourceImpl implements AccountingRemoteDataSource {
  const AccountingRemoteDataSourceImpl(this._dio);

  final Dio _dio;

  /// FinanceBee Accounts (ClickEntry) calls need the SSO session cookie.
  static final Options _clickEntry =
      Options(extra: const {RequestFlags.sessionCookie: true});

  @override
  Future<AccountingConnection> connectionHealth() async {
    final response = await _dio.get<dynamic>(ReceiptsEndpoints.connectionHealth);
    return AccountingModels.connectionFromJson(response.data);
  }

  @override
  Future<AccountingConnection> workspace() async {
    final response =
        await _dio.get<dynamic>(ReceiptsEndpoints.accountingWorkspace);
    return AccountingModels.connectionFromJson(response.data);
  }

  @override
  Future<({bool quickBooks, bool financeBeeAccounts})>
      providerAvailability() async {
    final (accountingStatus, xeroStatus) = await (
      _optionalGet(ReceiptsEndpoints.accountingStatus),
      _optionalGet(ReceiptsEndpoints.xeroStatus),
    ).wait;
    return AccountingModels.availabilityFromJson(
      accountingStatus: accountingStatus,
      xeroStatus: xeroStatus,
    );
  }

  @override
  Future<AccountingConnection> detailedStatus() async {
    final (accountingStatus, xeroStatus) = await (
      _optionalGet(ReceiptsEndpoints.accountingStatus),
      _optionalGet(ReceiptsEndpoints.xeroStatus),
    ).wait;
    final base = AccountingModels.detailedStatusFromJson(
      accountingStatus: accountingStatus,
      xeroStatus: xeroStatus,
    );
    final providerPath = !base.connected
        ? null
        : switch (base.system) {
            AccountingSystem.quickBooks => ReceiptsEndpoints.quickBooksStatus,
            AccountingSystem.financeBeeAccounts =>
              ReceiptsEndpoints.clickEntryStatus,
            _ => null,
          };
    if (providerPath == null) return base;
    return AccountingModels.detailedStatusFromJson(
      accountingStatus: accountingStatus,
      xeroStatus: xeroStatus,
      providerStatus: await _optionalGet(
        providerPath,
        options:
            providerPath == ReceiptsEndpoints.clickEntryStatus ? _clickEntry : null,
      ),
    );
  }

  /// Body of [path], or null when the request fails.
  Future<Object?> _optionalGet(String path, {Options? options}) async {
    try {
      return (await _dio.get<dynamic>(path, options: options)).data;
    } on DioException {
      return null;
    }
  }

  @override
  Future<void> selectProvider(AccountingSystem system) async {
    await _dio.post<dynamic>(
      ReceiptsEndpoints.accountingWorkspace,
      data: {'provider': system.apiValue},
      options: Options(
        contentType: Headers.jsonContentType,
        extra: {
          if (system == AccountingSystem.financeBeeAccounts)
            RequestFlags.sessionCookie: true,
        },
      ),
    );
  }

  @override
  Future<String> authorizationUrl(
    AccountingSystem system, {
    required bool processBacklog,
  }) async {
    final path = system == AccountingSystem.quickBooks
        ? ReceiptsEndpoints.quickBooksConnect
        : ReceiptsEndpoints.xeroConnect;
    final response = await _dio.get<dynamic>(
      path,
      queryParameters: {'process_backlog_enabled': '$processBacklog'},
    );
    final url = AccountingModels.authorizationUrl(response.data);
    if (url == null) {
      throw const ApiException(
        type: ApiErrorType.invalidResponse,
        message: 'Could not start the connection. Please try again.',
      );
    }
    return url;
  }

  @override
  Future<List<ClickEntryOrganisation>> clickEntryOrganisations() async {
    final response = await _dio.get<dynamic>(
      ReceiptsEndpoints.clickEntryOrganisations,
      options: _clickEntry,
    );
    return AccountingModels.organisationsFromJson(response.data);
  }

  @override
  Future<void> linkClickEntry(
    String organisationId, {
    required bool processBacklog,
  }) async {
    await _dio.post<dynamic>(
      ReceiptsEndpoints.clickEntryLink,
      data: {
        'organisation_id': int.tryParse(organisationId) ?? organisationId,
        'process_backlog_enabled': processBacklog,
      },
      options: _clickEntry.copyWith(contentType: Headers.jsonContentType),
    );
  }
}
