import 'package:dio/dio.dart';
import 'package:finance_bee/core/errors/exceptions.dart';
import 'package:finance_bee/core/common/result.dart';
import 'package:finance_bee/core/config/app_environment.dart';
import 'package:finance_bee/core/errors/failures.dart';
import 'package:finance_bee/core/network/dio_factory.dart';
import 'package:finance_bee/core/network/token_refresher.dart';
import 'package:finance_bee/core/storage/token_storage.dart';
import 'package:finance_bee/features/receipts/data/datasources/accounting_remote_datasource.dart';
import 'package:finance_bee/features/receipts/data/datasources/receipts_remote_datasource.dart';
import 'package:finance_bee/features/receipts/data/models/accounting_models.dart';
import 'package:finance_bee/features/receipts/data/models/receipt_models.dart';
import 'package:finance_bee/features/receipts/data/repositories/accounting_repository_impl.dart';
import 'package:finance_bee/features/receipts/data/repositories/receipts_repository_impl.dart';
import 'package:finance_bee/features/receipts/domain/entities/accounting_connection.dart';
import 'package:finance_bee/features/receipts/domain/entities/receipt_inbox.dart';
import 'package:finance_bee/features/receipts/domain/receipt_display_status.dart';
import 'package:finance_bee/features/receipts/domain/usecases/accounting_usecases.dart';
import 'package:finance_bee/features/receipts/domain/usecases/receipt_usecases.dart';
import 'package:finance_bee/features/receipts/presentation/services/receipts_sync.dart';
import 'package:finance_bee/features/receipts/presentation/viewmodels/accounting_connect_view_model.dart';
import 'package:finance_bee/features/receipts/presentation/viewmodels/receipt_detail_view_model.dart';
import 'package:finance_bee/features/receipts/presentation/viewmodels/receipt_inbox_view_model.dart';
import 'package:finance_bee/features/receipts/presentation/viewmodels/receipts_launch_view_model.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_api.dart';

const _env = AppEnvironment(
  ssoBaseUrl: 'https://sso.test',
  receiptsBaseUrl: 'https://receipts.test',
  pricingUrl: 'https://financebee.co.uk/pricing',
);

/// Lets queued fake HTTP futures and listeners run.
Future<void> _flush() async {
  for (var i = 0; i < 10; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

void main() {
  late FakeApiAdapter api;
  late ReceiptsRepositoryImpl receipts;
  late AccountingRepositoryImpl accounting;
  late ReceiptsSync sync;

  setUp(() async {
    api = FakeApiAdapter();
    sync = ReceiptsSync();
    final tokens = TokenStore(InMemoryTokenStorage('jwt'));
    await tokens.restore();
    final Dio dio = DioFactory.create(
      baseUrl: _env.receiptsBaseUrl,
      environment: _env,
      tokenStore: tokens,
      refresher: TokenRefresher(
        tokenStore: tokens,
        refresh: (_) async => throw UnimplementedError(),
        onSessionExpired: () async {},
      ),
      httpClientAdapter: api,
    );
    receipts = ReceiptsRepositoryImpl(
      remote: ReceiptsRemoteDataSourceImpl(dio, uploadTimeout: _env.uploadTimeout),
    );
    accounting = AccountingRepositoryImpl(AccountingRemoteDataSourceImpl(dio));
  });

  tearDown(() => sync.dispose());

  group('ReceiptModels', () {
    test('list query mirrors the website parameters', () {
      final params = ReceiptModels.listQueryParameters(
        const ReceiptListQuery(
          tab: ReceiptInboxTab.published,
          page: 2,
          search: '  tesco ',
        ),
      );

      expect(params, {
        'page': '2',
        'page_size': '25',
        'status': 'synced',
        'sort': 'date_desc',
        'q': 'tesco',
      });
    });

    test('summary accepts string amounts and public_id fallback', () {
      final summary = ReceiptModels.summaryFromJson({
        'public_id': 'pub_9',
        'status': 'extracted',
        'total': '1234.50',
        'currency': 'eur',
        'original_name': 'Scan.PDF',
        'inbox_issues': ['duplicate', 'account'],
      });

      expect(summary.id, 'pub_9');
      expect(summary.total, 1234.5);
      expect(summary.currency, 'EUR');
      expect(summary.isPdf, isTrue);
      expect(summary.isPossibleDuplicate, isTrue);
    });

    test('detail maps line items with both key styles', () {
      final detail = ReceiptModels.detailFromJson({
        ...FakePayloads.receipt(),
        'line_items': [
          {'description': 'A', 'qty': '2', 'amount': '1.255'},
          {'description': 'B', 'quantity': 0, 'unit_amount': 3, 'xero_account_code': '429'},
        ],
      });

      expect(detail.lineItems, hasLength(2));
      expect(detail.lineItems.first.lineAmount, 2.51);
      expect(detail.lineItems.last.quantity, 1);
      expect(detail.lineItems.last.accountCode, '429');
    });
  });

  group('Detailed accounting status (website getXeroStatus)', () {
    test('Xero takes the tenant name from /xero/status', () {
      final status = AccountingModels.detailedStatusFromJson(
        accountingStatus: {'connected': true, 'provider': 'xero', 'company_name': 'A'},
        xeroStatus: {'tenant_name': 'Xero Org'},
      );
      expect(status.companyName, 'Xero Org');
      expect(status.system, AccountingSystem.xero);
    });

    test('provider status overrides name and flags only when explicit', () {
      final status = AccountingModels.detailedStatusFromJson(
        accountingStatus: {
          'connected': true,
          'provider': 'quickbooks',
          'company_name': 'Fallback',
          'auto_push_enabled': true,
          'process_backlog_enabled': true,
        },
        xeroStatus: null,
        providerStatus: {'auto_push_enabled': false},
      );
      expect(status.companyName, 'Fallback');
      expect(status.autoPushEnabled, isFalse);
      expect(status.processBacklogEnabled, isTrue);
    });

    test('disconnected ignores provider status', () {
      final status = AccountingModels.detailedStatusFromJson(
        accountingStatus: {'connected': false, 'company_name': 'Gone Ltd'},
        xeroStatus: {'tenant_name': 'Ignored'},
        providerStatus: {'company_name': 'Ignored'},
      );
      expect(status.connected, isFalse);
      expect(status.companyName, 'Gone Ltd');
    });

    test('QuickBooks calls /api/qbo/status, Xero calls neither', () async {
      var provider = 'quickbooks';
      api
        ..on('GET', '/api/accounting/status',
            (_) => FakeReply(200, {'connected': true, 'provider': provider}))
        ..on('GET', '/api/qbo/status',
            (_) => const FakeReply(200, {'company_name': 'QB Co'}));

      final qb = await accounting.getStatus();
      expect((qb as Success<AccountingConnection>).data.companyName, 'QB Co');

      provider = 'xero';
      await accounting.getStatus();
      expect(api.calls('GET', '/api/qbo/status'), hasLength(1));
      expect(api.calls('GET', '/api/clickentry/status'), isEmpty);
    });
  });

  group('ReceiptDisplayStatus', () {
    ReceiptDisplayStatus statusOf(Map<String, Object?> json) =>
        ReceiptDisplayStatus.of(ReceiptModels.summaryFromJson(json));

    test('follows the website precedence', () {
      expect(statusOf(FakePayloads.receipt(status: 'synced')).label, 'Published');
      expect(statusOf(FakePayloads.receipt(status: 'push_failed')).tone, StatusTone.bad);
      expect(statusOf(FakePayloads.receipt(status: 'pending')).label, 'Reading');
      expect(
        statusOf(FakePayloads.receipt(issues: ['supplier', 'date'])).label,
        'Needs supplier +1',
      );
      expect(statusOf(FakePayloads.receipt(issues: ['duplicate'])).label, 'Ready');
    });
  });

  group('ReceiptInboxViewModel', () {
    ReceiptInboxViewModel build() => ReceiptInboxViewModel(
          listReceipts: ListReceiptsUseCase(receipts),
          getStats: GetReceiptStatsUseCase(receipts),
          checkConnection: CheckAccountingConnectionUseCase(accounting),
          getAccountingStatus: GetAccountingStatusUseCase(accounting),
          sync: sync,
          searchDebounce: const Duration(milliseconds: 1),
        );

    setUp(() {
      api
        ..on('GET', '/api/receipts/stats',
            (_) => FakeReply(200, FakePayloads.receiptStats(toReview: 30)))
        ..on('GET', '/api/accounting/connection-health',
            (_) => FakeReply(200, FakePayloads.connectionHealth(connected: true)));
    });

    test('loads the first page, stats and connection', () async {
      api.on('GET', '/api/receipts', (_) => FakeReply(
            200,
            FakePayloads.receiptsPage([FakePayloads.receipt()], totalPages: 2, total: 26),
          ));
      final vm = build();
      addTearDown(vm.dispose);

      await vm.init();

      expect(vm.items.single.vendorName, 'Tesco Stores');
      expect(vm.total, 26);
      expect(vm.hasMore, isTrue);
      expect(vm.stats?.toReview, 30);
      expect(vm.connection?.connected, isTrue);
    });

    test('loadMore appends the next page without duplicates', () async {
      api.on('GET', '/api/receipts', (request) {
        final page = request.uri.queryParameters['page'];
        return FakeReply(
          200,
          page == '1'
              ? FakePayloads.receiptsPage(
                  [FakePayloads.receipt(id: 'a'), FakePayloads.receipt(id: 'b')],
                  totalPages: 2,
                )
              : FakePayloads.receiptsPage(
                  [FakePayloads.receipt(id: 'b'), FakePayloads.receipt(id: 'c')],
                  page: 2,
                  totalPages: 2,
                ),
        );
      });
      final vm = build();
      addTearDown(vm.dispose);

      await vm.init();
      await vm.loadMore();

      expect(vm.items.map((r) => r.id), ['a', 'b', 'c']);
      expect(vm.hasMore, isFalse);
    });

    test('switching tab and searching re-query the API', () async {
      api.on('GET', '/api/receipts',
          (_) => FakeReply(200, FakePayloads.receiptsPage(const [])));
      final vm = build();
      addTearDown(vm.dispose);

      await vm.init();
      await vm.selectTab(ReceiptInboxTab.failed);
      vm.updateSearch('shell');
      await Future<void>.delayed(const Duration(milliseconds: 20));
      await _flush();

      final last = api.calls('GET', '/api/receipts').last.uri.queryParameters;
      expect(last['status'], 'failed');
      expect(last['q'], 'shell');
      expect(vm.isEmpty, isTrue);
    });

    test('list errors surface a message', () async {
      api.on('GET', '/api/receipts',
          (_) => const FakeReply(500, {'detail': 'boom'}));
      final vm = build();
      addTearDown(vm.dispose);

      await vm.init();

      expect(vm.error, isNotNull);
      expect(vm.items, isEmpty);
    });

    test('FinanceBee Accounts name comes from /api/clickentry/status',
        () async {
      api
        ..on('GET', '/api/receipts',
            (_) => FakeReply(200, FakePayloads.receiptsPage(const [])))
        ..on('GET', '/api/accounting/connection-health', (_) => FakeReply(
              200,
              FakePayloads.connectionHealth(connected: true, provider: 'clickentry'),
            ))
        ..on('GET', '/api/accounting/status', (_) => const FakeReply(200, {
              'connected': true,
              'provider': 'clickentry',
              'company_name': 'Old name',
            }))
        ..on('GET', '/api/clickentry/status', (_) => const FakeReply(200, {
              'company_name': 'Acme Books Ltd',
              'auto_push_enabled': true,
            }));
      final vm = build();
      addTearDown(vm.dispose);

      await vm.init();

      expect(vm.connection?.companyName, 'Acme Books Ltd');
      expect(vm.connection?.providerLabel, 'FinanceBee Accounts');
      expect(vm.connection?.autoPushEnabled, isTrue);
      expect(api.calls('GET', '/api/clickentry/status'), hasLength(1));
      expect(api.calls('GET', '/api/qbo/status'), isEmpty);
    });

    test('redirect=onboarding asks the screen to show the cards once',
        () async {
      api
        ..on('GET', '/api/receipts',
            (_) => FakeReply(200, FakePayloads.receiptsPage(const [])))
        ..on('GET', '/api/accounting/connection-health', (_) => const FakeReply(
              200,
              {'connected': false, 'redirect': 'onboarding'},
            ));
      final vm = build();
      addTearDown(vm.dispose);

      await vm.init();

      expect(vm.takeOnboardingRequest(), isTrue);
      await vm.loadConnection();
      expect(vm.takeOnboardingRequest(), isFalse);
    });

    test('a sync signal refreshes the list quietly', () async {
      api.on('GET', '/api/receipts',
          (_) => FakeReply(200, FakePayloads.receiptsPage([FakePayloads.receipt()])));
      final vm = build();
      addTearDown(vm.dispose);
      await vm.init();
      final before = api.calls('GET', '/api/receipts').length;

      sync.notifyChanged();
      await _flush();

      expect(api.calls('GET', '/api/receipts').length, before + 1);
      expect(vm.isLoading, isFalse);
    });
  });

  group('ReceiptsLaunchViewModel', () {
    Future<ReceiptsDestination> resolve(FakeReply reply) {
      api.on('GET', '/api/accounting/connection-health', (_) => reply);
      return ReceiptsLaunchViewModel(
        checkConnection: CheckAccountingConnectionUseCase(accounting),
      ).resolveDestination();
    }

    test('never connected goes to onboarding', () async {
      expect(
        await resolve(FakeReply(200, FakePayloads.connectionHealth())),
        ReceiptsDestination.chooseAccountingSoftware,
      );
    });

    test('transient health also goes to onboarding, like the website',
        () async {
      expect(
        await resolve(FakeReply(200, FakePayloads.connectionHealth(transient: true))),
        ReceiptsDestination.chooseAccountingSoftware,
      );
    });

    test('connected, needs reconnect or a failed request go to the inbox',
        () async {
      for (final reply in [
        FakeReply(200, FakePayloads.connectionHealth(connected: true)),
        FakeReply(200, FakePayloads.connectionHealth(needsReconnect: true)),
        const FakeReply(503),
      ]) {
        expect(await resolve(reply), ReceiptsDestination.inbox);
      }
    });
  });

  group('AccountingConnectViewModel', () {
    AccountingConnectViewModel build() => AccountingConnectViewModel(
          loadOnboarding: LoadAccountingOnboardingUseCase(accounting),
          connect: ConnectAccountingUseCase(accounting),
          linkOrganisation: LinkOrganisationUseCase(accounting),
          checkConnection: CheckAccountingConnectionUseCase(accounting),
        );

    setUp(() {
      api.on('POST', '/api/accounting/workspace', (_) => const FakeReply(200, {'ok': true}));
    });

    test('an already connected workspace skips the provider cards', () async {
      api.on('GET', '/api/accounting/workspace',
          (_) => FakeReply(200, FakePayloads.connectionHealth(connected: true)));
      final vm = build();
      addTearDown(vm.dispose);

      expect(await vm.init(), isTrue);
      expect(api.calls('GET', '/api/accounting/status'), isEmpty);
    });

    test('provider flags merge both status calls; accounting status wins',
        () async {
      api
        ..on('GET', '/api/accounting/workspace',
            (_) => FakeReply(200, FakePayloads.connectionHealth()))
        ..on('GET', '/api/accounting/status',
            (_) => const FakeReply(200, {'quickbooks_enabled': true}))
        ..on('GET', '/api/xero/status', (_) => const FakeReply(200, {
              'quickbooks_enabled': false,
              'clickentry_enabled': true,
            }));
      final vm = build();
      addTearDown(vm.dispose);

      expect(await vm.init(), isFalse);
      expect(vm.isChecking, isFalse);
      expect(vm.isAvailable(AccountingSystem.xero), isTrue);
      expect(vm.isAvailable(AccountingSystem.quickBooks), isTrue);
      expect(vm.isAvailable(AccountingSystem.financeBeeAccounts), isTrue);
    });

    test('failing status calls mean "Coming soon", not an error', () async {
      api
        ..on('GET', '/api/accounting/workspace',
            (_) => FakeReply(200, FakePayloads.connectionHealth()))
        ..on('GET', '/api/accounting/status', (_) => const FakeReply(500));
      final vm = build();
      addTearDown(vm.dispose);

      await vm.init();

      expect(vm.checkError, isNull);
      expect(vm.isAvailable(AccountingSystem.quickBooks), isFalse);
      expect(vm.isAvailable(AccountingSystem.financeBeeAccounts), isFalse);
    });

    test('a failing workspace call reports an error', () async {
      api.on('GET', '/api/accounting/workspace', (_) => const FakeReply(500));
      final vm = build();
      addTearDown(vm.dispose);

      expect(await vm.init(), isFalse);
      expect(vm.checkError, isNotNull);
    });

    test('Xero passes the backlog choice to the consent URL', () async {
      api.on('GET', '/api/xero/connect',
          (_) => const FakeReply(200, {'url': 'https://login.xero.com/x'}));
      final vm = build();
      addTearDown(vm.dispose);

      await vm.connect(AccountingSystem.xero, processBacklog: true);

      expect(
        api.calls('GET', '/api/xero/connect')
            .single
            .uri
            .queryParameters['process_backlog_enabled'],
        'true',
      );
    });

    test('Xero selects the provider then returns the consent URL', () async {
      api
        ..on('GET', '/api/xero/connect',
            (_) => const FakeReply(200, {'url': 'https://login.xero.com/x'}))
        ..on('GET', '/api/accounting/connection-health',
            (_) => FakeReply(200, FakePayloads.connectionHealth(connected: true)));
      final vm = build();
      addTearDown(vm.dispose);

      final result = await vm.connect(AccountingSystem.xero);

      expect(
        (result as Success<AccountingConnectResult>).data,
        isA<AuthorizeInBrowser>()
            .having((r) => r.url, 'url', 'https://login.xero.com/x'),
      );
      expect(
        api.calls('POST', '/api/accounting/workspace').single.data,
        {'provider': 'xero'},
      );
      expect(vm.isAwaitingAuthorization, isTrue);
      expect(await vm.confirmAuthorization(), isTrue);
      expect(vm.isAwaitingAuthorization, isFalse);
    });

    test('FinanceBee Accounts with one organisation links it directly',
        () async {
      api
        ..on('GET', '/api/accounting/clickentry/organisations',
            (_) => const FakeReply(200, {
                  'organisations': [
                    {'id': 7, 'name': 'Acme', 'is_admin': true},
                    {'id': 8, 'name': 'Read only', 'is_admin': false},
                  ],
                }))
        ..on('POST', '/api/accounting/clickentry/link',
            (_) => const FakeReply(200, {'ok': true}));
      final vm = build();
      addTearDown(vm.dispose);

      final result = await vm.connect(AccountingSystem.financeBeeAccounts);

      expect((result as Success).data, isA<AccountingConnected>());
      expect(
        (api.calls('POST', '/api/accounting/clickentry/link').single.data
            as Map)['organisation_id'],
        7,
      );
      for (final call in [
        api.calls('POST', '/api/accounting/workspace').single,
        api.calls('GET', '/api/accounting/clickentry/organisations').single,
        api.calls('POST', '/api/accounting/clickentry/link').single,
      ]) {
        expect(call.headers['Cookie'], 'token=jwt', reason: call.path);
        expect(bearerOf(call), 'jwt');
      }
      expect(vm.busySystem, isNull);
    });

    test('several organisations ask the user to choose', () async {
      api.on('GET', '/api/accounting/clickentry/organisations',
          (_) => const FakeReply(200, {
                'organisations': [
                  {'id': 1, 'name': 'One'},
                  {'id': 2, 'name': 'Two'},
                ],
              }));
      final vm = build();
      addTearDown(vm.dispose);

      final result = await vm.connect(AccountingSystem.financeBeeAccounts);

      expect(
        (result as Success).data,
        isA<ChooseOrganisation>()
            .having((r) => r.organisations.length, 'count', 2),
      );
    });

    test('no organisation is a validation error', () async {
      api.on('GET', '/api/accounting/clickentry/organisations',
          (_) => const FakeReply(200, {'organisations': []}));
      final vm = build();
      addTearDown(vm.dispose);

      final result = await vm.connect(AccountingSystem.financeBeeAccounts);

      final failure = (result as Error).failure;
      expect(failure, isA<ValidationFailure>());
      expect(failure.code, ApiErrorCodes.noOrganisation);
    });
  });

  group('ReceiptDetailViewModel', () {
    ReceiptDetailViewModel build() => ReceiptDetailViewModel(
          receiptId: 'rcpt_1',
          getReceipt: GetReceiptDetailUseCase(receipts),
          getFile: GetReceiptFileUseCase(receipts),
          deleteReceipt: DeleteReceiptUseCase(receipts),
          reExtract: ReExtractReceiptUseCase(receipts),
          sync: sync,
          pollInterval: const Duration(milliseconds: 5),
        );

    test('loads detail and file, delete notifies listeners of the list',
        () async {
      api
        ..on('GET', '/api/receipt/rcpt_1',
            (_) => FakeReply(200, FakePayloads.receipt()))
        ..on('GET', '/api/receipt/rcpt_1/file', (_) => const FakeReply(
              200,
              {'fake': true},
              {'content-type': 'application/pdf'},
            ))
        ..on('DELETE', '/api/receipt/rcpt_1',
            (_) => const FakeReply(200, {'ok': true}));
      final vm = build();
      addTearDown(vm.dispose);
      var changes = 0;
      final subscription = sync.changes.listen((_) => changes++);
      addTearDown(subscription.cancel);

      await vm.init();
      await _flush();

      expect(vm.receipt?.summary.vendorName, 'Tesco Stores');
      expect(vm.file?.isPdf, isTrue);

      expect(await vm.delete(), isNull);
      await _flush();
      expect(changes, 1);
    });

    test('re-extract polls until reading finishes', () async {
      var reads = 0;
      api
        ..on('GET', '/api/receipt/rcpt_1', (_) {
          reads++;
          return FakeReply(
            200,
            FakePayloads.receipt(status: reads == 2 ? 'pending' : 'extracted'),
          );
        })
        ..on('POST', '/api/receipt/rcpt_1/re-extract',
            (_) => const FakeReply(200, {'ok': true}));
      final vm = build();
      addTearDown(vm.dispose);

      await vm.load();
      expect(await vm.reExtract(), isNull);
      expect(vm.isReading, isTrue);

      await Future<void>.delayed(const Duration(milliseconds: 40));
      await _flush();

      expect(vm.isReading, isFalse);
      expect(
        api.calls('POST', '/api/receipt/rcpt_1/re-extract')
            .single
            .uri
            .queryParameters['force'],
        'true',
      );
    });

    test('403 explains missing access', () async {
      api.on('GET', '/api/receipt/rcpt_1',
          (_) => const FakeReply(403, {'detail': 'Forbidden'}));
      final vm = build();
      addTearDown(vm.dispose);

      await vm.load();

      expect(vm.receipt, isNull);
      expect(vm.error, isNotNull);
    });
  });

  test('sync stream stays usable for multiple listeners', () async {
    final events = <int>[];
    final a = sync.changes.listen((_) => events.add(1));
    final b = sync.changes.listen((_) => events.add(2));
    sync.notifyChanged();
    await _flush();
    await a.cancel();
    await b.cancel();
    expect(events, unorderedEquals([1, 2]));
  });
}
