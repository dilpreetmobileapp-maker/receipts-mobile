import 'package:finance_bee/app.dart';
import 'package:finance_bee/core/config/app_environment.dart';
import 'package:finance_bee/core/constants/app_constants.dart';
import 'package:finance_bee/core/di/injection.dart';
import 'package:finance_bee/core/routes/app_routes.dart';
import 'package:finance_bee/core/network/workspace_store.dart';
import 'package:finance_bee/core/storage/token_storage.dart';
import 'package:finance_bee/features/receipts/domain/entities/receipt_file.dart';
import 'package:finance_bee/features/receipts/presentation/services/receipt_file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'helpers/fake_api.dart';
import 'helpers/fake_oauth.dart';

const _env = AppEnvironment(
  ssoBaseUrl: 'https://sso.test',
  receiptsBaseUrl: 'https://receipts.test',
  pricingUrl: 'https://financebee.co.uk/pricing',
);

class _NoopPicker implements ReceiptFilePicker {
  @override
  Future<List<ReceiptFile>> pick(ReceiptSource source) async => const [];

  @override
  Future<void> openSettings() async {}
}

void main() {
  late FakeApiAdapter api;
  late InMemoryTokenStorage storage;
  late FakeOAuthBrowser browser;

  setUp(() {
    api = FakeApiAdapter();
    storage = InMemoryTokenStorage();
    browser = FakeOAuthBrowser((_) async => Uri.parse(oauthCallback));
  });

  Future<void> launchApp(WidgetTester tester) async {
    final dependencies = AppDependencies.create(
      environment: _env,
      tokenStorage: storage,
      workspaceIdStorage: InMemoryWorkspaceIdStorage(),
      httpClientAdapter: api,
      filePicker: _NoopPicker(),
      oauthBrowser: browser,
    );
    await tester.pumpWidget(FinanceBeeApp(dependencies: dependencies));
    await tester.pump();
  }

  /// Lets fake HTTP futures resolve and route transitions finish.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pump(const Duration(milliseconds: 150));
    }
  }

  String locationOf(WidgetTester tester, Finder finder) =>
      GoRouter.of(tester.element(finder)).state.uri.toString();

  testWidgets('no stored token: splash then sign in', (tester) async {
    await launchApp(tester);
    expect(find.text(AppConstants.appName), findsOneWidget);

    await tester.pump(AppConstants.splashDuration);
    await settle(tester);

    expect(find.text('Email'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
    expect(api.requests, isEmpty);
  });

  testWidgets('Create account tab navigates to sign up screen', (tester) async {
    await launchApp(tester);
    await tester.pump(AppConstants.splashDuration);
    await settle(tester);

    await tester.tap(find.text('Create account').first);
    await settle(tester);

    expect(find.text('Full name'), findsOneWidget);
    expect(locationOf(tester, find.text('Full name')), AppRoutes.createAccount);
  });

  testWidgets('Google button signs in through the system browser',
      (tester) async {
    browser = FakeOAuthBrowser(
      (_) async => Uri.parse('$oauthCallback?code=one-time'),
    );
    api
      ..on(
        'GET',
        '/auth/oauth/google/start',
        (_) => FakeReply(200, {
          'provider': 'google',
          'auth_url': authUrlWithNext(oauthCallback),
        }),
      )
      ..on('POST', '/auth/oauth/mobile/token', (request) {
        expect((request.data as Map)['code'], 'one-time');
        return FakeReply(200, FakePayloads.token('jwt-google'));
      })
      ..on('GET', '/auth/me', (request) {
        expect(bearerOf(request), 'jwt-google');
        return FakeReply(200, FakePayloads.ssoUser());
      });

    await launchApp(tester);
    await tester.pump(AppConstants.splashDuration);
    await settle(tester);

    await tester.ensureVisible(find.text('Google'));
    await tester.tap(find.text('Google'));
    await settle(tester);

    expect(browser.opened, hasLength(1));
    expect(find.text('Welcome back, Jane'), findsOneWidget);
    expect(await storage.read(), 'jwt-google');
  });

  testWidgets('Microsoft button explains when SSO cannot return to the app',
      (tester) async {
    api.on(
      'GET',
      '/auth/oauth/microsoft/start',
      (_) => FakeReply(200, {
        'provider': 'microsoft',
        'auth_url': authUrlWithNext('/'),
      }),
    );

    await launchApp(tester);
    await tester.pump(AppConstants.splashDuration);
    await settle(tester);

    await tester.ensureVisible(find.text('Microsoft'));
    await tester.tap(find.text('Microsoft'));
    await settle(tester);

    expect(browser.opened, isEmpty);
    expect(find.textContaining('Microsoft sign-in for the app'), findsOneWidget);
    expect(find.text('Email'), findsOneWidget);
  });

  testWidgets('two-step verification: code screen after password, then home',
      (tester) async {
    api
      ..on(
        'POST',
        '/auth/login',
        (_) => const FakeReply(200, {
          'ok': true,
          'mfa_required': true,
          'challenge_token': 'mfa-challenge',
        }),
      )
      ..on('POST', '/auth/mfa/verify', (request) {
        final code = (request.data as Map)['code'];
        return code == '123456'
            ? FakeReply(200, FakePayloads.token('jwt-mfa'))
            : const FakeReply(400, {
                'detail': {'error': 'invalid_code', 'message': 'Invalid code'},
              });
      })
      ..on('GET', '/auth/me', (request) {
        expect(bearerOf(request), 'jwt-mfa');
        return FakeReply(200, FakePayloads.ssoUser());
      });

    await launchApp(tester);
    await tester.pump(AppConstants.splashDuration);
    await settle(tester);

    await tester.enterText(find.byType(TextFormField).at(0), 'jane@financebee.co.uk');
    await tester.enterText(find.byType(TextFormField).at(1), 'Password1');
    await tester.tap(find.widgetWithText(ElevatedButton, 'Sign in'));
    await settle(tester);

    expect(find.text('Two-step verification'), findsOneWidget);
    expect(await storage.read(), isNull);

    final verify = find.widgetWithText(ElevatedButton, 'Verify');
    await tester.enterText(find.byType(TextFormField), '000000');
    await tester.pump();
    await tester.ensureVisible(verify);
    await tester.tap(verify);
    await settle(tester);
    expect(find.textContaining('That code is not correct'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField), '123456');
    await tester.pump();
    await tester.ensureVisible(verify);
    await tester.tap(verify);
    await settle(tester);

    expect(find.text('Welcome back, Jane'), findsOneWidget);
    expect(await storage.read(), 'jwt-mfa');
  });

  testWidgets('sign in calls SSO login + me, then shows home', (tester) async {
    api
      ..on('POST', '/auth/login', (request) {
        expect(request.headers['X-FinanceBee-Client'], 'mobile');
        expect(request.headers.containsKey('Authorization'), isFalse);
        return FakeReply(200, FakePayloads.token('jwt-1'));
      })
      ..on('GET', '/auth/me', (request) {
        expect(bearerOf(request), 'jwt-1');
        return FakeReply(200, FakePayloads.ssoUser());
      })
      ..on('GET', '/api/me', (_) => FakeReply(200, FakePayloads.receiptsProfile()))
      ..on(
        'GET',
        '/api/accounting/connection-health',
        (_) => FakeReply(200, FakePayloads.connectionHealth()),
      )
      ..on(
        'GET',
        '/api/accounting/workspace',
        (_) => FakeReply(200, FakePayloads.connectionHealth()),
      )
      ..on(
        'GET',
        '/api/accounting/status',
        (_) => const FakeReply(200, {
          'connected': false,
          'quickbooks_enabled': true,
          'clickentry_enabled': false,
        }),
      )
      ..on(
        'GET',
        '/api/receipts',
        (_) => FakeReply(200, FakePayloads.receiptsPage([FakePayloads.receipt()])),
      )
      ..on(
        'GET',
        '/api/receipts/stats',
        (_) => FakeReply(200, FakePayloads.receiptStats()),
      );

    await launchApp(tester);
    await tester.pump(AppConstants.splashDuration);
    await settle(tester);

    await tester.enterText(find.byType(TextFormField).at(0), 'jane@financebee.co.uk');
    await tester.enterText(find.byType(TextFormField).at(1), 'Password1');
    await tester.tap(find.widgetWithText(ElevatedButton, 'Sign in'));
    await settle(tester);

    expect(find.text('Welcome back, Jane'), findsOneWidget);
    expect(find.text('Receipts'), findsOneWidget);
    expect(locationOf(tester, find.text('Receipts')), AppRoutes.home);
    expect(await storage.read(), 'jwt-1');

    // Never connected: Launch lands on accounting onboarding.
    await tester.tap(find.text('Launch'));
    await settle(tester);
    expect(find.text('Choose your accounting software'), findsOneWidget);
    expect(find.text('Connect Xero'), findsOneWidget);
    expect(find.text('Connect QuickBooks'), findsOneWidget);
    expect(find.text('COMING SOON'), findsOneWidget);
    expect(api.calls('GET', '/api/accounting/workspace'), hasLength(1));

    await tester.tap(find.text('Upload receipts'));
    await settle(tester);
    expect(find.text('Take a photo'), findsOneWidget);
    expect(api.calls('GET', '/api/me'), hasLength(1));
    expect(bearerOf(api.calls('GET', '/api/receipts').single), 'jwt-1');
  });

  testWidgets('connected workspace: Launch opens receipts with the inbox list',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 2400));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    storage = InMemoryTokenStorage('stored-jwt');
    api
      ..on('GET', '/auth/me', (_) => FakeReply(200, FakePayloads.ssoUser()))
      ..on('GET', '/api/me', (_) => FakeReply(200, FakePayloads.receiptsProfile()))
      ..on(
        'GET',
        '/api/accounting/connection-health',
        (_) => FakeReply(
          200,
          FakePayloads.connectionHealth(
            connected: true,
            provider: 'xero',
            companyName: 'Acme Ltd',
          ),
        ),
      )
      ..on('GET', '/api/receipts', (request) {
        expect(request.uri.queryParameters['status'], 'to_review');
        return FakeReply(
          200,
          FakePayloads.receiptsPage([
            FakePayloads.receipt(),
            FakePayloads.receipt(id: 'rcpt_2', vendor: 'Shell', issues: ['supplier']),
          ]),
        );
      })
      ..on(
        'GET',
        '/api/receipts/stats',
        (_) => FakeReply(200, FakePayloads.receiptStats()),
      )
      ..on(
        'GET',
        '/api/receipt/rcpt_1',
        (_) => FakeReply(200, {
          ...FakePayloads.receipt(),
          'total_net': '35.42',
          'line_items': [
            {'description': 'Groceries', 'qty': 2, 'amount': '21.25'},
          ],
        }),
      );

    await launchApp(tester);
    await tester.pump(AppConstants.splashDuration);
    await settle(tester);

    await tester.tap(find.text('Launch'));
    await settle(tester);

    expect(find.text('Choose your accounting software'), findsNothing);
    expect(find.text('Connected to Xero · Acme Ltd'), findsOneWidget);
    expect(find.text('Tesco Stores'), findsOneWidget);
    expect(find.text('Shell'), findsOneWidget);
    expect(find.text('Needs supplier'), findsOneWidget);
    expect(find.text('£42.50'), findsWidgets);

    await tester.tap(find.text('Tesco Stores'));
    await settle(tester);

    expect(find.text('Line items (1)'), findsOneWidget);
    expect(find.text('Groceries'), findsOneWidget);
    expect(find.text('INV-rcpt_1'), findsOneWidget);
  });

  testWidgets('invalid credentials show an error and stay on sign in',
      (tester) async {
    api.on(
      'POST',
      '/auth/login',
      (_) => const FakeReply(401, {'detail': 'Invalid credentials'}),
    );

    await launchApp(tester);
    await tester.pump(AppConstants.splashDuration);
    await settle(tester);

    await tester.enterText(find.byType(TextFormField).at(0), 'jane@financebee.co.uk');
    await tester.enterText(find.byType(TextFormField).at(1), 'wrong-pass');
    await tester.tap(find.widgetWithText(ElevatedButton, 'Sign in'));
    await settle(tester);

    expect(find.textContaining('Incorrect email or password'), findsOneWidget);
    expect(await storage.read(), isNull);
  });

  testWidgets('create account registers, then opens sign in with email filled',
      (tester) async {
    api.on('POST', '/auth/register', (request) {
      expect(request.data, {
        'email': 'new@financebee.co.uk',
        'password': 'Password1',
        'full_name': 'New User',
      });
      return const FakeReply(201, {
        'ok': true,
        'user_id': '7b1c0f0e-0000-4000-8000-000000000001',
        'pending_activation': true,
        'email': 'new@financebee.co.uk',
      });
    });

    await launchApp(tester);
    await tester.pump(AppConstants.splashDuration);
    await settle(tester);
    await tester.tap(find.text('Create account').first);
    await settle(tester);

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'New User');
    await tester.enterText(fields.at(1), 'new@financebee.co.uk');
    await tester.enterText(fields.at(2), 'Password1');
    await tester.enterText(fields.at(3), 'Password1');
    final submit = find.widgetWithText(ElevatedButton, 'Create account');
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await settle(tester);

    expect(api.calls('POST', '/auth/register'), hasLength(1));
    expect(locationOf(tester, find.text('Password')), startsWith(AppRoutes.signIn));
    expect(find.textContaining('Account created!'), findsOneWidget);
    final email = tester.widget<TextFormField>(find.byType(TextFormField).at(0));
    expect(email.controller!.text, 'new@financebee.co.uk');
    expect(await storage.read(), isNull);
  });

  testWidgets('existing email on create account shows a clear error',
      (tester) async {
    api.on(
      'POST',
      '/auth/register',
      (_) => const FakeReply(409, {'detail': 'Email already registered'}),
    );

    await launchApp(tester);
    await tester.pump(AppConstants.splashDuration);
    await settle(tester);
    await tester.tap(find.text('Create account').first);
    await settle(tester);

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Jane Doe');
    await tester.enterText(fields.at(1), 'jane@financebee.co.uk');
    await tester.enterText(fields.at(2), 'Password1');
    await tester.enterText(fields.at(3), 'Password1');
    final submit = find.widgetWithText(ElevatedButton, 'Create account');
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await settle(tester);

    expect(find.textContaining('already exists'), findsOneWidget);
    expect(find.text('Full name'), findsOneWidget);
  });

  testWidgets('unverified email explains and can resend the activation link',
      (tester) async {
    api
      ..on(
        'POST',
        '/auth/login',
        (_) => const FakeReply(403, {'detail': 'email_not_verified'}),
      )
      ..on('POST', '/auth/resend-activation', (request) {
        expect(request.data, {'email': 'new@financebee.co.uk'});
        return const FakeReply(200, {'ok': true});
      });

    await launchApp(tester);
    await tester.pump(AppConstants.splashDuration);
    await settle(tester);

    await tester.enterText(find.byType(TextFormField).at(0), 'new@financebee.co.uk');
    await tester.enterText(find.byType(TextFormField).at(1), 'Password1');
    await tester.tap(find.widgetWithText(ElevatedButton, 'Sign in'));
    await settle(tester);

    expect(find.textContaining('verify your email'), findsOneWidget);
    await tester.ensureVisible(find.text('Resend activation email'));
    await tester.tap(find.text('Resend activation email'));
    await settle(tester);

    expect(api.calls('POST', '/auth/resend-activation'), hasLength(1));
    expect(find.textContaining('Activation email sent'), findsOneWidget);
  });

  testWidgets('stored token is restored via /auth/me', (tester) async {
    storage = InMemoryTokenStorage('stored-jwt');
    api.on('GET', '/auth/me', (_) => FakeReply(200, FakePayloads.ssoUser()));

    await launchApp(tester);
    await tester.pump(AppConstants.splashDuration);
    await settle(tester);

    expect(find.text('Welcome back, Jane'), findsOneWidget);
    expect(bearerOf(api.requests.single), 'stored-jwt');
  });

  testWidgets('revoked token with failed refresh returns to sign in',
      (tester) async {
    storage = InMemoryTokenStorage('revoked-jwt');
    api
      ..on('GET', '/auth/me',
          (_) => const FakeReply(401, {'detail': 'Token has been revoked'}))
      ..on('POST', '/auth/refresh',
          (_) => const FakeReply(401, {'detail': 'Invalid token'}));

    await launchApp(tester);
    await tester.pump(AppConstants.splashDuration);
    await settle(tester);

    expect(find.text('Email'), findsOneWidget);
    expect(await storage.read(), isNull);
    expect(api.calls('POST', '/auth/refresh').single.headers['X-FinanceBee-Client'],
        'mobile');
  });

  testWidgets('SSO outage at startup keeps the user signed in', (tester) async {
    storage = InMemoryTokenStorage('stored-jwt');
    api.on(
      'GET',
      '/auth/me',
      (_) => const FakeReply(503, {
        'detail': {'error': 'auth_unavailable', 'message': 'Try again shortly.'},
      }),
    );

    await launchApp(tester);
    await tester.pump(AppConstants.splashDuration);
    await settle(tester);

    expect(find.text('Receipts'), findsOneWidget);
    expect(await storage.read(), 'stored-jwt');
  });

  testWidgets('logout calls SSO and clears storage even on failure',
      (tester) async {
    storage = InMemoryTokenStorage('stored-jwt');
    api
      ..on('GET', '/auth/me', (_) => FakeReply(200, FakePayloads.ssoUser()))
      ..on('POST', '/auth/logout', (_) => const FakeReply(500));

    await launchApp(tester);
    await tester.pump(AppConstants.splashDuration);
    await settle(tester);

    await tester.tap(find.bySemanticsLabel('Sign out'));
    await settle(tester);

    expect(api.calls('POST', '/auth/logout'), hasLength(1));
    expect(await storage.read(), isNull);
    expect(find.text('Email'), findsOneWidget);
  });
}
