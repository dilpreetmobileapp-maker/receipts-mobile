import '../../../../core/common/cancellation.dart';
import '../../../../core/common/result.dart';
import '../../../../shared/domain/entitlements.dart';
import '../entities/receipt_file.dart';
import '../entities/receipt_inbox.dart';
import '../entities/receipt_record.dart';
import '../entities/receipt_status.dart';
import '../entities/receipts_profile.dart';
import '../receipt_file_policy.dart';
import '../repositories/receipts_repository.dart';

class ListWorkspacesUseCase {
  const ListWorkspacesUseCase(this._repository);

  final ReceiptsRepository _repository;

  Future<Result<WorkspaceCatalog>> call() => _repository.listWorkspaces();
}

class GetReceiptsProfileUseCase {
  const GetReceiptsProfileUseCase(this._repository);

  final ReceiptsRepository _repository;

  Future<Result<ReceiptsProfile>> call() => _repository.getProfile();
}

class UploadReceiptUseCase {
  const UploadReceiptUseCase(this._repository);

  final ReceiptsRepository _repository;

  Future<Result<ReceiptUploadResult>> call(
    ReceiptFile file, {
    Entitlements entitlements = const Entitlements(),
    UploadChannel channel = UploadChannel.manual,
    UploadProgressCallback? onProgress,
    Cancellation? cancellation,
  }) async {
    final invalid = ReceiptFilePolicy.validate(
      file,
      maxBytes: entitlements.maxFileBytes,
    );
    if (invalid != null) return Error(invalid);

    return _repository.upload(
      file,
      channel: channel,
      onProgress: onProgress,
      cancellation: cancellation,
    );
  }
}

class GetReceiptStatusesUseCase {
  const GetReceiptStatusesUseCase(this._repository);

  final ReceiptsRepository _repository;

  Future<Result<List<ReceiptStatusInfo>>> call(List<String> receiptIds) {
    if (receiptIds.isEmpty) return Future.value(const Success([]));
    return _repository.getStatuses(receiptIds);
  }
}

class ListReceiptsUseCase {
  const ListReceiptsUseCase(this._repository);

  final ReceiptsRepository _repository;

  Future<Result<ReceiptPage>> call(ReceiptListQuery query) =>
      _repository.listReceipts(query);
}

class GetReceiptStatsUseCase {
  const GetReceiptStatsUseCase(this._repository);

  final ReceiptsRepository _repository;

  Future<Result<ReceiptStats>> call() => _repository.getStats();
}

class GetReceiptDetailUseCase {
  const GetReceiptDetailUseCase(this._repository);

  final ReceiptsRepository _repository;

  Future<Result<ReceiptDetail>> call(String id) => _repository.getReceipt(id);
}

class GetReceiptFileUseCase {
  const GetReceiptFileUseCase(this._repository);

  final ReceiptsRepository _repository;

  Future<Result<ReceiptFileContent>> call(String id) =>
      _repository.getReceiptFile(id);
}

class DeleteReceiptUseCase {
  const DeleteReceiptUseCase(this._repository);

  final ReceiptsRepository _repository;

  Future<Result<void>> call(String id) => _repository.deleteReceipt(id);
}

class ReExtractReceiptUseCase {
  const ReExtractReceiptUseCase(this._repository);

  final ReceiptsRepository _repository;

  Future<Result<void>> call(String id) => _repository.reExtract(id);
}
