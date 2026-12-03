enum ReceiptProcessingStatus {
  pending('pending', 'Processing'),
  extracted('extracted', 'Extracted'),
  draft('draft', 'Draft'),
  confirmed('confirmed', 'Confirmed'),
  synced('synced', 'Synced'),
  error('error', 'Failed'),
  skipped('skipped', 'Skipped'),
  pushFailed('push_failed', 'Push failed'),
  unknown('unknown', 'Unknown');

  const ReceiptProcessingStatus(this.apiValue, this.label);

  final String apiValue;
  final String label;

  static ReceiptProcessingStatus fromApi(String? value) {
    return values.firstWhere(
      (status) => status.apiValue == value,
      orElse: () => ReceiptProcessingStatus.unknown,
    );
  }

  /// Extraction is still running; keep polling `batch-status`.
  bool get isProcessing => this == ReceiptProcessingStatus.pending;

  bool get isFailure =>
      this == ReceiptProcessingStatus.error ||
      this == ReceiptProcessingStatus.pushFailed;
}

/// One row of `POST /api/receipts/batch-status`.
class ReceiptStatusInfo {
  const ReceiptStatusInfo({
    required this.id,
    required this.found,
    this.receiptId,
    this.status = ReceiptProcessingStatus.unknown,
    this.ingestStatus,
    this.ingestChannel,
    this.xeroBillId,
  });

  /// The id that was requested.
  final String id;
  final bool found;
  final String? receiptId;
  final ReceiptProcessingStatus status;
  final String? ingestStatus;
  final String? ingestChannel;
  final String? xeroBillId;
}

/// Outcome of `POST /api/upload`.
class ReceiptUploadResult {
  const ReceiptUploadResult({
    required this.receiptId,
    required this.isDuplicate,
    required this.status,
    this.message,
    this.reextractRecommended = false,
  });

  final String receiptId;

  /// The same file bytes were uploaded before; open [receiptId] instead.
  final bool isDuplicate;
  final ReceiptProcessingStatus status;
  final String? message;
  final bool reextractRecommended;
}
