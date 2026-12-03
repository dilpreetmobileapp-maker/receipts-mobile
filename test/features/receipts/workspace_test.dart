import 'package:dio/dio.dart';
import 'package:finance_bee/core/common/result.dart';
import 'package:finance_bee/core/config/app_environment.dart';
import 'package:finance_bee/core/network/api_headers.dart';
import 'package:finance_bee/core/network/dio_factory.dart';
import 'package:finance_bee/core/network/token_refresher.dart';
import 'package:finance_bee/core/network/workspace_store.dart';
import 'package:finance_bee/core/storage/token_storage.dart';
import 'package:finance_bee/features/receipts/data/datasources/receipts_remote_datasource.dart';
import 'package:finance_bee/features/receipts/data/models/receipt_models.dart';
import 'package:finance_bee/features/receipts/data/repositories/receipts_repository_impl.dart';
import 'package:finance_bee/features/receipts/domain/entities/workspace.dart';
import 'package:finance_bee/features/receipts/domain/usecases/receipt_usecases.dart';
import 'package:finance_bee/features/receipts/presentation/viewmodels/workspace_controller.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_api.dart';

void main() {
  group('ReceiptModels.workspacesFromJson', () {
    test('reads a wrapped list and public_id', () {
      final workspaces = ReceiptModels.workspacesFromJson({
        'workspaces': [
          {'public_id': 'ws_a', 'name': 'Alpha Ltd'},
          {'public_id': 'ws_b', 'company_name': 'Beta'},
          {'name': 'missing id'},
        ],
      });

      expect(workspaces, hasLength(2));
      expect(workspaces.first.publicId, 'ws_a');
      expect(workspaces.first.name, 'Alpha Ltd');
      expect(workspaces.last.name, 'Beta');
    });

    test('accepts a bare list', () {
      final workspaces = ReceiptModels.workspacesFromJson([
        {'public_id': 'ws_1', 'display_name': 'One'},
      ]);
      expect(workspaces.single.publicId, 'ws_1');
      expect(workspaces.single.name, 'One');
    });

    test('reads website companies with id (not only public_id)', () {
      final workspaces = ReceiptModels.workspacesFromJson({
        'companies': [
          {'id': 'ws_a', 'name': 'Alpha Ltd', 'is_active': true},
          {'id': 42, 'company_name': 'Beta'},
        ],
        'active_company_id': 'ws_a',
      });
      expect(workspaces, hasLength(2));
      expect(workspaces.first.publicId, 'ws_a');
      expect(workspaces.first.isDefault, isTrue);
      expect(workspaces.last.publicId, '42');
      expect(
        ReceiptModels.activeCompanyIdFromJson({
          'active_company_id': 'ws_a',
        }),
        'ws_a',
      );
    });

    test('reads company_switcher from /api/me', () {
      final switcher = ReceiptModels.companySwitcherFromJson({
        'email': 'a@b.com',
        'user_id': 1,
        'company_switcher': {
          'companies': [
            {'id': 'ws_me', 'name': 'From Me'},
          ],
          'active_company_id': 'ws_me',
        },
      });
      expect(switcher.workspaces.single.publicId, 'ws_me');
      expect(switcher.activeCompanyId, 'ws_me');
    });
  });

  group('WorkspaceInterceptor', () {
    const env = AppEnvironment(
      ssoBaseUrl: 'https://sso.test',
      receiptsBaseUrl: 'https://receipts.test',
      pricingUrl: 'https://financebee.co.uk/pricing',
    );

    test('sends X-Workspace-Id once a company is selected', () async {
      final api = FakeApiAdapter();
      final store = WorkspaceStore(InMemoryWorkspaceIdStorage());
      await store.select('ws_alpha');
      final tokens = TokenStore(InMemoryTokenStorage('jwt'));
      await tokens.restore();

      final dio = DioFactory.create(
        baseUrl: env.receiptsBaseUrl,
        environment: env,
        tokenStore: tokens,
        refresher: TokenRefresher(
          tokenStore: tokens,
          refresh: (_) async => throw UnimplementedError(),
          onSessionExpired: () async {},
        ),
        httpClientAdapter: api,
        workspaceStore: store,
      );

      api.on('GET', '/api/me', (request) {
        expect(request.headers[ApiHeaders.workspaceId], 'ws_alpha');
        return FakeReply(200, FakePayloads.receiptsProfile());
      });
      api.on('GET', '/api/workspaces', (request) {
        expect(request.headers.containsKey(ApiHeaders.workspaceId), isFalse);
        return const FakeReply(200, {
          'workspaces': [
            {'public_id': 'ws_alpha', 'name': 'Alpha'},
          ],
        });
      });

      await dio.get<dynamic>('/api/me');
      await dio.get<dynamic>(
        '/api/workspaces',
        options: Options(extra: const {RequestFlags.skipWorkspace: true}),
      );
    });
  });

  group('WorkspaceController', () {
    late FakeApiAdapter api;
    late WorkspaceStore store;
    late WorkspaceController controller;

    setUp(() async {
      api = FakeApiAdapter();
      store = WorkspaceStore(InMemoryWorkspaceIdStorage());
      final tokens = TokenStore(InMemoryTokenStorage('jwt'));
      await tokens.restore();
      const env = AppEnvironment(
        ssoBaseUrl: 'https://sso.test',
        receiptsBaseUrl: 'https://receipts.test',
        pricingUrl: 'https://financebee.co.uk/pricing',
      );
      final dio = DioFactory.create(
        baseUrl: env.receiptsBaseUrl,
        environment: env,
        tokenStore: tokens,
        refresher: TokenRefresher(
          tokenStore: tokens,
          refresh: (_) async => throw UnimplementedError(),
          onSessionExpired: () async {},
        ),
        httpClientAdapter: api,
        workspaceStore: store,
      );
      final repository = ReceiptsRepositoryImpl(
        remote: ReceiptsRemoteDataSourceImpl(
          dio,
          uploadTimeout: env.uploadTimeout,
        ),
      );
      controller = WorkspaceController(
        listWorkspaces: ListWorkspacesUseCase(repository),
        store: store,
      );
    });

    tearDown(() => controller.dispose());

    test('404 keeps the old single-tenant flow without a header id', () async {
      api.on(
        'GET',
        '/api/workspaces',
        (_) => const FakeReply(404, {'detail': 'Not Found'}),
      );

      await controller.load();

      expect(controller.phase, WorkspacePhase.unsupported);
      expect(controller.canOperate, isTrue);
      expect(store.id, isNull);
    });

    test('auto-selects when only one company is returned', () async {
      api.on(
        'GET',
        '/api/workspaces',
        (_) => const FakeReply(200, {
          'workspaces': [
            {'public_id': 'ws_only', 'name': 'Solo Co'},
          ],
        }),
      );

      await controller.load();

      expect(controller.phase, WorkspacePhase.ready);
      expect(controller.selected?.publicId, 'ws_only');
      expect(store.id, 'ws_only');
    });

    test('asks the user to choose when several companies exist', () async {
      api.on(
        'GET',
        '/api/workspaces',
        (_) => FakeReply(200, {
          'workspaces': [
            for (final id in ['ws_a', 'ws_b'])
              {'public_id': id, 'name': id},
          ],
        }),
      );

      await controller.load();

      expect(controller.phase, WorkspacePhase.needsSelection);
      expect(controller.canOperate, isFalse);

      await controller.select(
        const Workspace(publicId: 'ws_b', name: 'ws_b'),
      );

      expect(controller.phase, WorkspacePhase.ready);
      expect(store.id, 'ws_b');
    });

    test('restores a previously saved company when it is still available',
        () async {
      await store.select('ws_b');
      api.on(
        'GET',
        '/api/workspaces',
        (_) => const FakeReply(200, {
          'workspaces': [
            {'public_id': 'ws_a', 'name': 'A'},
            {'public_id': 'ws_b', 'name': 'B'},
          ],
        }),
      );

      await controller.load();

      expect(controller.selected?.name, 'B');
      expect(controller.phase, WorkspacePhase.ready);
    });

    test('repository maps 404 to unsupported catalog', () async {
      api.on(
        'GET',
        '/api/workspaces',
        (_) => const FakeReply(404, {'detail': 'Not Found'}),
      );
      final tokens = TokenStore(InMemoryTokenStorage('jwt'));
      await tokens.restore();
      const env = AppEnvironment(
        ssoBaseUrl: 'https://sso.test',
        receiptsBaseUrl: 'https://receipts.test',
        pricingUrl: 'https://financebee.co.uk/pricing',
      );
      final repository = ReceiptsRepositoryImpl(
        remote: ReceiptsRemoteDataSourceImpl(
          DioFactory.create(
            baseUrl: env.receiptsBaseUrl,
            environment: env,
            tokenStore: tokens,
            refresher: TokenRefresher(
              tokenStore: tokens,
              refresh: (_) async => throw UnimplementedError(),
              onSessionExpired: () async {},
            ),
            httpClientAdapter: api,
          ),
          uploadTimeout: env.uploadTimeout,
        ),
      );

      final result = await repository.listWorkspaces();
      final catalog = (result as Success).data;
      expect(catalog.supported, isFalse);
    });
  });
}
