import 'dart:io';

import 'package:dio/dio.dart';

import '../../../../core/common/cancellation.dart';
import '../../../../core/common/result.dart';
import '../../../../core/errors/failure_mapper.dart';
import '../../../../core/errors/failures.dart';
import '../../domain/entities/receipt_file.dart';
import '../../domain/entities/receipt_inbox.dart';
import '../../domain/entities/receipt_record.dart';
import '../../domain/entities/receipt_status.dart';
import '../../domain/entities/receipts_profile.dart';
import '../../domain/receipt_file_policy.dart';
import '../../domain/repositories/receipts_repository.dart';
import '../datasources/receipts_remote_datasource.dart';

typedef FileHeaderReader = Future<List<int>> Function(String path, int length);

class ReceiptsRepositoryImpl implements ReceiptsRepository {
  ReceiptsRepositoryImpl({
    required ReceiptsRemoteDataSource remote,
    FileHeaderReader? readHeader,
  })  : _remote = remote,
        _readHeader = readHeader ?? _readFileHeader;

  final ReceiptsRemoteDataSource _remote;
  final FileHeaderReader _readHeader;

  @override
  Future<Result<WorkspaceCatalog>> listWorkspaces() async {
    try {
      return Success(await _remote.listWorkspaces());
    } on DioException catch (e) {
      // Older receipts deployments do not expose multi-company yet.
      if (e.response?.statusCode == 404) {
        return const Success(WorkspaceCatalog.unsupported());
      }
      return Error(FailureMapper.map(e));
    } catch (e) {
      return Error(FailureMapper.map(e));
    }
  }

  @override
  Future<Result<ReceiptsProfile>> getProfile() => guardResult(_remote.getProfile);

  @override
  Future<Result<ReceiptUploadResult>> upload(
    ReceiptFile file, {
    UploadChannel channel = UploadChannel.manual,
    UploadProgressCallback? onProgress,
    Cancellation? cancellation,
  }) async {
    final header = await guardResult(
      () => _readHeader(file.path, ReceiptFilePolicy.signatureLength),
    );
    switch (header) {
      case Error():
        return const Error(ValidationFailure('This file could not be read.'));
      case Success(:final data)
          when !ReceiptFilePolicy.matchesSignature(file.extension, data):
        return const Error(ValidationFailure(ReceiptFilePolicy.contentMismatch));
      case Success():
        break;
    }

    final cancelToken = CancelToken();
    cancellation?.onCancel(cancelToken.cancel);

    return guardResult(
      () => _remote.upload(
        file,
        channel: channel,
        cancelToken: cancelToken,
        onSendProgress: onProgress == null
            ? null
            : (sent, total) {
                if (total > 0) onProgress((sent / total).clamp(0, 1));
              },
      ),
    );
  }

  @override
  Future<Result<List<ReceiptStatusInfo>>> getStatuses(List<String> receiptIds) {
    return guardResult(() async {
      final ids = receiptIds.toSet().toList(growable: false);
      const size = ReceiptsRemoteDataSource.maxBatchSize;
      final chunks = [
        for (var i = 0; i < ids.length; i += size)
          ids.sublist(i, (i + size).clamp(0, ids.length)),
      ];
      final results = await Future.wait(chunks.map(_remote.batchStatus));
      return results.expand((chunk) => chunk).toList(growable: false);
    });
  }

  @override
  Future<Result<ReceiptPage>> listReceipts(ReceiptListQuery query) =>
      guardResult(() => _remote.listReceipts(query));

  @override
  Future<Result<ReceiptStats>> getStats() => guardResult(_remote.getStats);

  @override
  Future<Result<ReceiptDetail>> getReceipt(String id) =>
      guardResult(() => _remote.getReceipt(id));

  @override
  Future<Result<ReceiptFileContent>> getReceiptFile(String id) =>
      guardResult(() => _remote.getReceiptFile(id));

  @override
  Future<Result<void>> deleteReceipt(String id) =>
      guardResult(() => _remote.deleteReceipt(id));

  @override
  Future<Result<void>> reExtract(String id) =>
      guardResult(() => _remote.reExtract(id));

  static Future<List<int>> _readFileHeader(String path, int length) async {
    final raf = await File(path).open();
    try {
      return await raf.read(length);
    } finally {
      await raf.close();
    }
  }
}
