import 'dart:io';

import 'package:dio/dio.dart';
import 'package:finance_bee/core/common/result.dart';
import 'package:finance_bee/core/config/app_environment.dart';
import 'package:finance_bee/core/errors/failures.dart';
import 'package:finance_bee/core/network/dio_factory.dart';
import 'package:finance_bee/core/network/token_refresher.dart';
import 'package:finance_bee/core/storage/token_storage.dart';
import 'package:finance_bee/features/receipts/data/datasources/receipts_remote_datasource.dart';
import 'package:finance_bee/features/receipts/data/repositories/receipts_repository_impl.dart';
import 'package:finance_bee/features/receipts/domain/entities/receipt_file.dart';
import 'package:finance_bee/features/receipts/domain/entities/receipt_status.dart';
import 'package:finance_bee/features/receipts/domain/receipt_file_policy.dart';
import 'package:finance_bee/features/receipts/domain/usecases/receipt_usecases.dart';
import 'package:finance_bee/features/receipts/presentation/services/receipt_file_picker.dart';
import 'package:finance_bee/features/receipts/presentation/viewmodels/receipt_upload_view_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../helpers/fake_api.dart';

const _jpegHeader = [0xFF, 0xD8, 0xFF, 0xE0, 0, 0, 0, 0, 0, 0, 0, 0];
const _receipt = ReceiptFile(path: '/tmp/r.jpg', name: 'r.jpg', sizeBytes: 2048);

/// A real JPEG-signed file, since Dio streams the upload from disk.
ReceiptFile _writeTempReceipt() {
  final dir = Directory.systemTemp.createTempSync('fb_receipt');
  final file = File('${dir.path}/receipt.jpg')
    ..writeAsBytesSync([..._jpegHeader, ...List.filled(2036, 0)]);
  return ReceiptFile(path: file.path, name: 'receipt.jpg', sizeBytes: 2048);
}

class _FakePicker implements ReceiptFilePicker {
  _FakePicker(this.files, {this.error});

  final List<ReceiptFile> files;
  final Object? error;
  int settingsOpened = 0;

  @override
  Future<List<ReceiptFile>> pick(ReceiptSource source) async {
    if (error case final error?) throw error;
    return files;
  }

  @override
  Future<void> openSettings() async => settingsOpened++;
}

void main() {
  group('mediaAccessDecision', () {
    test('Allow / While using / Only this time / limited all proceed', () {
      expect(mediaAccessDecision(PermissionStatus.granted), MediaAccessDecision.allow);
      expect(mediaAccessDecision(PermissionStatus.limited), MediaAccessDecision.allow);
      expect(
        mediaAccessDecision(PermissionStatus.provisional),
        MediaAccessDecision.allow,
      );
    });

    test('first ask and soft deny ask again; permanent goes to Settings', () {
      expect(mediaAccessDecision(PermissionStatus.denied), MediaAccessDecision.ask);
      expect(
        mediaAccessDecision(PermissionStatus.permanentlyDenied),
        MediaAccessDecision.blocked,
      );
      expect(
        mediaAccessDecision(PermissionStatus.restricted),
        MediaAccessDecision.blocked,
      );
    });
  });

  group('ReceiptFilePolicy', () {
    test('rejects unsupported extensions and oversize files', () {
      expect(
        ReceiptFilePolicy.validate(
          const ReceiptFile(path: 'a', name: 'a.docx', sizeBytes: 10),
          maxBytes: 100,
        )?.message,
        ReceiptFilePolicy.unsupportedType,
      );
      expect(
        ReceiptFilePolicy.validate(
          const ReceiptFile(path: 'a', name: 'a.png', sizeBytes: 101),
          maxBytes: 100,
        ),
        isA<ValidationFailure>(),
      );
      expect(ReceiptFilePolicy.validate(_receipt, maxBytes: 4096), isNull);
    });

    test('checks magic bytes against the extension', () {
      expect(ReceiptFilePolicy.matchesSignature('.jpg', _jpegHeader), isTrue);
      expect(ReceiptFilePolicy.matchesSignature('.pdf', '%PDF-1.7'.codeUnits), isTrue);
      expect(ReceiptFilePolicy.matchesSignature('.pdf', _jpegHeader), isFalse);
      expect(
        ReceiptFilePolicy.matchesSignature('.webp', 'RIFF\x00\x00\x00\x00WEBP'.codeUnits),
        isTrue,
      );
    });
  });

  group('Receipts API', () {
    const env = AppEnvironment(
      ssoBaseUrl: 'https://sso.test',
      receiptsBaseUrl: 'https://receipts.test',
      pricingUrl: 'https://financebee.co.uk/pricing',
    );

    late FakeApiAdapter api;
    late ReceiptsRepositoryImpl repository;

    setUp(() async {
      api = FakeApiAdapter();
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
      );
      repository = ReceiptsRepositoryImpl(
        remote: ReceiptsRemoteDataSourceImpl(dio, uploadTimeout: env.uploadTimeout),
        readHeader: (_, _) async => _jpegHeader,
      );
    });

    test('batch-status is chunked to 200 ids per request', () async {
      api.on('POST', '/api/receipts/batch-status', (request) {
        final ids = (request.data as Map)['ids'] as List;
        expect(ids.length, lessThanOrEqualTo(200));
        return FakeReply(200, {
          'receipts': [
            for (final id in ids) {'id': id, 'found': true, 'status': 'extracted'},
          ],
        });
      });

      final result = await repository.getStatuses([
        for (var i = 0; i < 450; i++) 'r$i',
      ]);

      expect(api.calls('POST', '/api/receipts/batch-status'), hasLength(3));
      expect((result as Success<List<ReceiptStatusInfo>>).data, hasLength(450));
    });

    test('rejects a file whose bytes do not match its extension', () async {
      final mismatched = ReceiptsRepositoryImpl(
        remote: ReceiptsRemoteDataSourceImpl(Dio(), uploadTimeout: env.uploadTimeout),
        readHeader: (_, _) async => '%PDF-1.4'.codeUnits,
      );

      final result = await mismatched.upload(_receipt);

      expect(
        (result as Error).failure.message,
        ReceiptFilePolicy.contentMismatch,
      );
    });

    test('profile maps entitlements and superadmin flag', () async {
      api.on(
        'GET',
        '/api/me',
        (_) => FakeReply(200, FakePayloads.receiptsProfile(isSuperadmin: true)),
      );

      final result = await repository.getProfile();
      final profile = (result as Success).data;

      expect(profile.isSuperadmin, isTrue);
      expect(profile.canUpload, isFalse);
      expect(profile.entitlements.maxFileBytes, 5 * 1024 * 1024);
    });

    ReceiptUploadViewModel buildViewModel({ReceiptFilePicker? picker}) {
      return ReceiptUploadViewModel(
        getProfile: GetReceiptsProfileUseCase(repository),
        uploadReceipt: UploadReceiptUseCase(repository),
        getStatuses: GetReceiptStatusesUseCase(repository),
        filePicker: picker ?? _FakePicker([_writeTempReceipt()]),
        pollInterval: const Duration(milliseconds: 10),
      );
    }

    test('denied camera access asks first, then points to Settings', () async {
      api.on('GET', '/api/me', (_) => FakeReply(200, FakePayloads.receiptsProfile()));

      final askAgain = buildViewModel(
        picker: _FakePicker(
          const [],
          error: const MediaPermissionDenied(ReceiptSource.camera, permanently: false),
        ),
      );
      await askAgain.loadProfile();
      final soft = await askAgain.pickAndUpload(ReceiptSource.camera);
      expect(soft?.canOpenSettings, isFalse);
      expect(soft?.message, contains('camera access'));
      expect(askAgain.items, isEmpty);
      askAgain.dispose();

      final picker = _FakePicker(
        const [],
        error: const MediaPermissionDenied(ReceiptSource.gallery, permanently: true),
      );
      final blocked = buildViewModel(picker: picker);
      await blocked.loadProfile();
      final hard = await blocked.pickAndUpload(ReceiptSource.gallery);
      expect(hard?.canOpenSettings, isTrue);
      expect(hard?.title, 'Allow photo access');
      expect(blocked.isPicking, isFalse);

      await blocked.openSettings();
      expect(picker.settingsOpened, 1);
      blocked.dispose();

      final files = buildViewModel(
        picker: _FakePicker(
          const [],
          error: const MediaPermissionDenied(ReceiptSource.files, permanently: true),
        ),
      );
      await files.loadProfile();
      final fileProblem = await files.pickAndUpload(ReceiptSource.files);
      expect(fileProblem?.title, 'Allow file access');
      expect(fileProblem?.message, startsWith('File access is turned off'));
      files.dispose();
    });

    test('upload view model uploads then polls until extracted', () async {
      var polls = 0;
      api
        ..on('GET', '/api/me', (_) => FakeReply(200, FakePayloads.receiptsProfile()))
        ..on('POST', '/api/upload', (request) {
          expect(request.uri.queryParameters['channel'], 'manual');
          return const FakeReply(200, {
            'receipt_id': 'rcpt_1',
            'processing': true,
            'status': 'pending',
            'message': 'Receipt received. Extracting details…',
          });
        })
        ..on('POST', '/api/receipts/batch-status', (_) {
          polls++;
          return FakeReply(200, {
            'receipts': [
              {
                'id': 'rcpt_1',
                'found': true,
                'receipt_id': 'rcpt_1',
                'status': polls < 2 ? 'pending' : 'extracted',
              },
            ],
          });
        });

      final vm = buildViewModel();
      await vm.loadProfile();
      await vm.pickAndUpload(ReceiptSource.gallery);
      await Future<void>.delayed(const Duration(milliseconds: 120));

      final item = vm.items.single;
      expect(item.message, isNull);
      expect(item.receiptId, 'rcpt_1');
      expect(item.phase, UploadPhase.completed);
      expect(item.status, ReceiptProcessingStatus.extracted);
      vm.dispose();
    });

    test('duplicate upload keeps the existing receipt id', () async {
      api
        ..on('GET', '/api/me', (_) => FakeReply(200, FakePayloads.receiptsProfile()))
        ..on('POST', '/api/upload', (_) => const FakeReply(200, {
              'duplicate': true,
              'receipt_id': 'rcpt_existing',
              'message': 'This receipt was already uploaded.',
              'data': {},
              'meta': {'file_hash': 'abc', 'duplicate': true},
            }))
        ..on('POST', '/api/receipts/batch-status', (_) => const FakeReply(200, {
              'receipts': [
                {'id': 'rcpt_existing', 'found': true, 'status': 'draft'},
              ],
            }));

      final vm = buildViewModel();
      await vm.loadProfile();
      await vm.pickAndUpload(ReceiptSource.files);
      await Future<void>.delayed(const Duration(milliseconds: 60));

      final item = vm.items.single;
      expect(item.phase, UploadPhase.duplicate);
      expect(item.receiptId, 'rcpt_existing');
      expect(item.status, ReceiptProcessingStatus.draft);
      vm.dispose();
    });

    test('missing ai_extraction entitlement blocks picking', () async {
      api.on(
        'GET',
        '/api/me',
        (_) => FakeReply(200, FakePayloads.receiptsProfile(aiExtraction: false)),
      );

      final vm = buildViewModel();
      await vm.loadProfile();

      expect(vm.block?.offersUpgrade, isTrue);
      expect(vm.canPick, isFalse);
      vm.dispose();
    });

    test('403 entitlement_required on upload shows the upgrade block', () async {
      api
        ..on('GET', '/api/me', (_) => FakeReply(200, FakePayloads.receiptsProfile()))
        ..on('POST', '/api/upload', (_) => const FakeReply(403, {
              'detail': {
                'error': 'entitlement_required',
                'entitlement': 'ai_extraction',
                'message': 'Upgrade to use AI extraction.',
                'upgrade_url': 'https://financebee.co.uk/pricing',
              },
            }));

      final vm = buildViewModel();
      await vm.loadProfile();
      await vm.pickAndUpload(ReceiptSource.camera);
      await Future<void>.delayed(const Duration(milliseconds: 30));

      expect(vm.items.single.phase, UploadPhase.failed);
      expect(vm.block?.upgradeUrl, 'https://financebee.co.uk/pricing');
      vm.dispose();
    });
  });
}
