import '../../../../core/common/cancellation.dart';
import '../../../../core/common/result.dart';
import '../entities/receipt_file.dart';
import '../entities/receipt_inbox.dart';
import '../entities/receipt_record.dart';
import '../entities/receipt_status.dart';
import '../entities/receipts_profile.dart';
import '../entities/workspace.dart';

typedef UploadProgressCallback = void Function(double progress);

/// Result of `GET /api/workspaces`.
class WorkspaceCatalog {
  const WorkspaceCatalog(
    this.workspaces, {
    this.activeCompanyId,
  }) : supported = true;

  /// Server answered 404 — older receipts builds without multi-company.
  const WorkspaceCatalog.unsupported()
      : workspaces = const [],
        supported = false,
        activeCompanyId = null;

  final List<Workspace> workspaces;
  final bool supported;

  /// Website `active_company_id`.
  final String? activeCompanyId;
}

abstract interface class ReceiptsRepository {
  Future<Result<WorkspaceCatalog>> listWorkspaces();

  Future<Result<ReceiptsProfile>> getProfile();

  /// Uploads [file] for OCR. Validates type and byte signature first.
  Future<Result<ReceiptUploadResult>> upload(
    ReceiptFile file, {
    UploadChannel channel = UploadChannel.manual,
    UploadProgressCallback? onProgress,
    Cancellation? cancellation,
  });

  /// Fetches statuses for any number of ids (chunked to the API limit).
  Future<Result<List<ReceiptStatusInfo>>> getStatuses(List<String> receiptIds);

  Future<Result<ReceiptPage>> listReceipts(ReceiptListQuery query);

  Future<Result<ReceiptStats>> getStats();

  Future<Result<ReceiptDetail>> getReceipt(String id);

  /// The original uploaded image or PDF.
  Future<Result<ReceiptFileContent>> getReceiptFile(String id);

  Future<Result<void>> deleteReceipt(String id);

  /// Runs OCR again on an existing receipt.
  Future<Result<void>> reExtract(String id);
}
