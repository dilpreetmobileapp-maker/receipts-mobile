import 'dart:typed_data';

import 'receipt_status.dart';

/// One row of `GET /api/receipts`.
class ReceiptSummary {
  const ReceiptSummary({
    required this.id,
    required this.status,
    this.originalName,
    this.vendor,
    this.reference,
    this.receiptDate,
    this.total,
    this.tax,
    this.currency = 'GBP',
    this.ingestStatus,
    this.ingestChannel,
    this.attentionStatus,
    this.inboxIssues = const [],
    this.inboxAccounts = const [],
    this.pushFailureReason,
    this.ingestError,
    this.autoPushSkipReason,
    this.uploadedAt,
  });

  final String id;
  final ReceiptProcessingStatus status;
  final String? originalName;
  final String? vendor;
  final String? reference;
  final DateTime? receiptDate;
  final num? total;
  final num? tax;
  final String currency;
  final String? ingestStatus;
  final String? ingestChannel;
  final String? attentionStatus;

  /// Missing data flags, e.g. `supplier`, `account`, `duplicate`.
  final List<String> inboxIssues;
  final List<String> inboxAccounts;
  final String? pushFailureReason;
  final String? ingestError;
  final String? autoPushSkipReason;
  final DateTime? uploadedAt;

  static const Set<String> _readingIngestStates = {'stored', 'queued', 'processing'};

  /// OCR has not finished yet.
  bool get isReading =>
      status == ReceiptProcessingStatus.pending ||
      _readingIngestStates.contains(ingestStatus);

  bool get isPossibleDuplicate => inboxIssues.contains('duplicate');

  bool get isPdf => originalName?.toLowerCase().endsWith('.pdf') ?? false;

  String? get vendorName {
    final name = vendor?.trim();
    return name == null || name.isEmpty ? null : name;
  }
}

class ReceiptLineItem {
  const ReceiptLineItem({
    this.description,
    this.quantity = 1,
    this.unitAmount = 0,
    this.accountCode,
  });

  final String? description;
  final num quantity;
  final num unitAmount;
  final String? accountCode;

  num get lineAmount => (quantity * unitAmount * 100).round() / 100;
}

/// `GET /api/receipt/{id}`.
class ReceiptDetail {
  const ReceiptDetail({
    required this.summary,
    this.dueDate,
    this.totalNet,
    this.taxRate,
    this.supplierAddress,
    this.supplierVatNumber,
    this.xeroBillId,
    this.lineItems = const [],
  });

  final ReceiptSummary summary;
  final DateTime? dueDate;
  final num? totalNet;
  final num? taxRate;
  final String? supplierAddress;
  final String? supplierVatNumber;

  /// Bill id in the connected accounting system once published.
  final String? xeroBillId;
  final List<ReceiptLineItem> lineItems;

  String get id => summary.id;
}

/// `GET /api/receipt/{id}/file`.
class ReceiptFileContent {
  const ReceiptFileContent({required this.bytes, this.contentType});

  final Uint8List bytes;
  final String? contentType;

  bool get isImage => contentType?.startsWith('image/') ?? false;
  bool get isPdf => contentType?.contains('pdf') ?? false;
}
