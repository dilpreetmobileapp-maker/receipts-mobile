import 'entities/receipt_record.dart';
import 'entities/receipt_status.dart';

enum StatusTone { ok, info, warn, bad }

/// User-facing status of a receipt, using the same rules as the website.
class ReceiptDisplayStatus {
  const ReceiptDisplayStatus(this.label, this.tone, [this.detail]);

  final String label;
  final StatusTone tone;
  final String? detail;

  static const Map<String, String> _issueLabels = {
    'supplier': 'Needs supplier',
    'account': 'Needs account',
    'total': 'Needs total',
    'date': 'Needs date',
    'reference': 'Needs invoice number',
    'duplicate': 'Possible duplicate',
  };

  static ReceiptDisplayStatus of(ReceiptSummary receipt) {
    switch (receipt.status) {
      case ReceiptProcessingStatus.synced:
        return const ReceiptDisplayStatus('Published', StatusTone.ok);
      case ReceiptProcessingStatus.pushFailed:
        return ReceiptDisplayStatus(
          'Publish failed',
          StatusTone.bad,
          receipt.pushFailureReason,
        );
      case ReceiptProcessingStatus.error:
        return ReceiptDisplayStatus(
          'Could not read',
          StatusTone.bad,
          receipt.ingestError,
        );
      default:
        break;
    }

    if (receipt.attentionStatus == 'waiting_for_pages') {
      return const ReceiptDisplayStatus('Waiting for pages', StatusTone.info);
    }
    if (receipt.isReading) {
      return const ReceiptDisplayStatus('Reading', StatusTone.info);
    }
    if (receipt.attentionStatus == 'needs_attention') {
      return const ReceiptDisplayStatus(
        'Pages missing',
        StatusTone.warn,
        'Incomplete invoice timed out',
      );
    }

    final issues =
        receipt.inboxIssues.where((issue) => issue != 'duplicate').toList();
    if (issues.isNotEmpty) {
      final first = _issueLabels[issues.first] ?? 'Needs a check';
      return ReceiptDisplayStatus(
        issues.length > 1 ? '$first +${issues.length - 1}' : first,
        StatusTone.warn,
        issues.map((issue) => _issueLabels[issue] ?? issue).join(', '),
      );
    }

    final skipReason = receipt.autoPushSkipReason;
    return ReceiptDisplayStatus(
      'Ready',
      StatusTone.ok,
      skipReason == null || skipReason.isEmpty
          ? null
          : 'Not auto-published: $skipReason',
    );
  }

  static String channelLabel(String? channel) {
    return switch (channel?.toLowerCase()) {
      'quick_drop' => 'Upload',
      'invoice_group' => 'Merged invoice',
      'watcher' => 'Folder Watcher',
      'onedrive' => 'OneDrive',
      'google_drive' => 'Google Drive',
      'dropbox' => 'Dropbox',
      'email' => 'Email',
      'whatsapp' => 'WhatsApp',
      _ => 'Manual upload',
    };
  }
}
