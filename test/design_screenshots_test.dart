import 'dart:io';
import 'dart:typed_data';

import 'package:finance_bee/app.dart';
import 'package:finance_bee/shared/brand/brand_mark.dart';
import 'package:finance_bee/core/config/app_environment.dart';
import 'package:finance_bee/core/di/injection.dart';
import 'package:finance_bee/core/errors/failures.dart';
import 'package:finance_bee/core/network/workspace_store.dart';
import 'package:finance_bee/core/routes/app_routes.dart';
import 'package:finance_bee/core/storage/token_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:finance_bee/features/receipts/presentation/screens/choose_accounting_software_screen.dart';
import 'package:finance_bee/features/receipts/presentation/screens/receipts_screen.dart';
import 'package:finance_bee/features/receipts/presentation/viewmodels/workspace_controller.dart';
import 'package:finance_bee/features/receipts/presentation/widgets/workspace_selector_chip.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'helpers/fake_api.dart';

/// Phone-sized PNGs of every designed screen, written to design_screenshots/.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const env = AppEnvironment(
    ssoBaseUrl: 'https://sso.test',
    receiptsBaseUrl: 'https://receipts.test',
    pricingUrl: 'https://financebee.co.uk/pricing',
  );

  setUpAll(() async {
    final inter = FontLoader('Inter')
      ..addFont(rootBundle.load('assets/fonts/Inter-Regular.ttf'))
      ..addFont(rootBundle.load('assets/fonts/Inter-Medium.ttf'))
      ..addFont(rootBundle.load('assets/fonts/Inter-SemiBold.ttf'))
      ..addFont(rootBundle.load('assets/fonts/Inter-Bold.ttf'))
      ..addFont(rootBundle.load('assets/fonts/Inter-ExtraBold.ttf'));
    await inter.load();

    final flutterRoot =
        Platform.environment['FLUTTER_ROOT'] ?? '/Users/apple/Downloads/flutter';
    final icons = File(
      '$flutterRoot/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    );
    if (icons.existsSync()) {
      final bytes = icons.readAsBytesSync();
      final iconsFont = FontLoader('MaterialIcons')
        ..addFont(
          Future<ByteData>.value(ByteData.sublistView(Uint8List.fromList(bytes))),
        );
      await iconsFont.load();
    }
  });

  Future<void> warmLogos(WidgetTester tester) async {
    await tester.runAsync(() async {
      final context = tester.element(find.byType(FinanceBeeApp));
      await precacheImage(const AssetImage(BrandLockup.asset), context);
      await precacheImage(const AssetImage(BrandLockup.assetOnDark), context);
      await precacheImage(const AssetImage(BrandLogo.asset), context);
    });
    await tester.pump();
  }

  Future<void> shoot(WidgetTester tester, String name) async {
    await tester.pump();
    await expectLater(
      find.byType(FinanceBeeApp),
      matchesGoldenFile('design_screenshots/$name.png'),
    );
  }

  /// GoRouter applies the new page on the next frame, then the transition runs.
  Future<void> settleRoute(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
  }

  void phone(WidgetTester tester) {
    tester.view.devicePixelRatio = 2;
    tester.view.physicalSize = const Size(430 * 2, 932 * 2);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  AppDependencies guestApp(FakeApiAdapter api) {
    api.on('GET', '/auth/me', (_) => const FakeReply(401, {'detail': 'no'}));
    return AppDependencies.create(
      environment: env,
      tokenStorage: InMemoryTokenStorage(),
      workspaceIdStorage: InMemoryWorkspaceIdStorage(),
      httpClientAdapter: api,
    );
  }

  AppDependencies signedInApp(FakeApiAdapter api) {
    api.on(
      'GET',
      '/auth/me',
      (_) => FakeReply(200, FakePayloads.ssoUser()),
    );
    api.on(
      'GET',
      '/api/workspaces',
      (_) => const FakeReply(200, {
        'companies': [
          {'id': 'ws_acme', 'name': 'Acme Ltd'},
          {'id': 'ws_beta', 'name': 'Beta Trading'},
        ],
      }),
    );
    api.on(
      'GET',
      '/api/me',
      (_) => FakeReply(200, FakePayloads.receiptsProfile()),
    );
    api.on(
      'GET',
      '/api/receipts',
      (_) => const FakeReply(200, {
        'receipts': [
          {
            'id': 'rcpt_1',
            'status': 'extracted',
            'vendor': 'Paperchase',
            'original_name': 'receipt.jpg',
            'total': 24.5,
          },
        ],
        'total': 1,
        'page': 1,
        'total_pages': 1,
      }),
    );
    api.on(
      'GET',
      '/api/receipts/stats',
      (_) => const FakeReply(200, {
        'to_review': 1,
        'ready': 0,
        'processing': 0,
        'failed': 0,
      }),
    );
    api.on(
      'GET',
      '/api/accounting/connection-health',
      (_) => const FakeReply(200, {'connected': false}),
    );
    api.on(
      'GET',
      '/api/accounting/workspace',
      (_) => const FakeReply(200, {'connected': false}),
    );
    api.on('GET', '/api/accounting/status', (_) => const FakeReply(200, {}));
    api.on('GET', '/api/xero/status', (_) => const FakeReply(200, {}));
    api.on(
      'GET',
      '/api/receipt/rcpt_1',
      (_) => const FakeReply(200, {
        'id': 'rcpt_1',
        'status': 'extracted',
        'vendor': 'Paperchase',
        'original_name': 'receipt.jpg',
        'total': 24.5,
        'currency': 'GBP',
        'invoice_number': 'INV-1042',
        'supplier_address': '12 High Street, London',
      }),
    );
    return AppDependencies.create(
      environment: env,
      tokenStorage: InMemoryTokenStorage('jwt'),
      workspaceIdStorage: InMemoryWorkspaceIdStorage(),
      httpClientAdapter: api,
    );
  }

  testWidgets('guest screens', (tester) async {
    phone(tester);
    await tester.pumpWidget(
      FinanceBeeApp(dependencies: guestApp(FakeApiAdapter())),
    );
    await tester.pump();
    await warmLogos(tester);
    await tester.pump(const Duration(milliseconds: 700));
    await shoot(tester, '01-splash');

    await tester.pump(const Duration(milliseconds: 1600));
    await tester.pump(const Duration(milliseconds: 600));
    await shoot(tester, '02-sign-in');

    GoRouter.of(tester.element(find.text('Welcome back'))).push(
      AppRoutes.twoStep,
      extra: const MfaRequiredFailure('challenge'),
    );
    await settleRoute(tester);
    expect(find.text('Two-step verification'), findsOneWidget);
    await shoot(tester, '04-two-step');

    GoRouter.of(tester.element(find.text('Two-step verification'))).go(
      AppRoutes.createAccount,
    );
    await settleRoute(tester);
    expect(find.text('Full name'), findsOneWidget);
    await shoot(tester, '03-create-account');

    GoRouter.of(tester.element(find.text('Full name'))).go(
      AppRoutes.forgotPassword,
    );
    await settleRoute(tester);
    expect(find.textContaining('coming soon'), findsOneWidget);
    await shoot(tester, '05-forgot-password');

    GoRouter.of(tester.element(find.text('Forgot password'))).go(
      AppRoutes.pricing,
    );
    await settleRoute(tester);
    expect(find.text('Pricing'), findsWidgets);
    await shoot(tester, '06-pricing');
  });

  testWidgets('signed-in screens', (tester) async {
    phone(tester);
    await tester.pumpWidget(
      FinanceBeeApp(dependencies: signedInApp(FakeApiAdapter())),
    );
    await tester.pump();
    await warmLogos(tester);
    await tester.pump(const Duration(milliseconds: 1600));
    await tester.pump(const Duration(milliseconds: 700));
    await shoot(tester, '07-home');

    await tester.ensureVisible(find.text('Launch'));
    await tester.tap(find.text('Launch'));
    await settleRoute(tester);
    await shoot(tester, '08-receipts-opening');

    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 50));
      if (find.text('Acme Ltd').evaluate().isNotEmpty) break;
    }
    expect(find.text('Acme Ltd'), findsWidgets);
    await tester.pump(const Duration(milliseconds: 400));
    await shoot(tester, '10-choose-company');

    Navigator.of(tester.element(find.text('Acme Ltd'))).pop();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await shoot(tester, '09-receipts');

    tester.widget<WorkspaceSelectorChip>(find.byType(WorkspaceSelectorChip)).onTap();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Acme Ltd'), findsWidgets);

    final receiptsContext = tester.element(find.byType(ReceiptsScreen));
    final workspace = receiptsContext.read<WorkspaceController>();
    final acme = workspace.workspaces.firstWhere((item) => item.name == 'Acme Ltd');
    Navigator.of(tester.element(find.text('Acme Ltd'))).pop(acme);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 900));
    await shoot(tester, '11-receipts-company-selected');

    final router = GoRouter.of(tester.element(find.byType(ReceiptsScreen)));
    router.go(AppRoutes.chooseAccountingSoftware);
    for (var i = 0; i < 25; i++) {
      await tester.pump(const Duration(milliseconds: 100));
      if (find.text('Connect Xero').evaluate().isNotEmpty) break;
    }
    await tester.pump(const Duration(milliseconds: 450));
    await shoot(tester, '12-choose-accounting');

    final detailAnchor = find.text('Connect Xero').evaluate().isNotEmpty
        ? find.text('Connect Xero')
        : find.byType(ChooseAccountingSoftwareScreen);
    GoRouter.of(tester.element(detailAnchor)).push(
      AppRoutes.receiptDetail('rcpt_1'),
    );
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 800));
    await shoot(tester, '13-receipt-detail');
    await tester.pump(const Duration(seconds: 1));
  });
}
