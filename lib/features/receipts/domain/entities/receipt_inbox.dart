import 'receipt_record.dart';

/// Inbox tabs, matching the Receipts website.
enum ReceiptInboxTab {
  toReview(
    apiStatus: 'to_review',
    label: 'To review',
    emptyTitle: 'Nothing to review',
    emptyBody: 'Documents that need a supplier, an account or a check land here.',
  ),
  ready(
    apiStatus: 'ready',
    label: 'Ready',
    emptyTitle: 'Nothing ready to publish',
    emptyBody: 'Documents with a supplier, date, reference, total and an '
        'account on every line wait here.',
  ),
  processing(
    apiStatus: 'processing',
    label: 'Processing',
    emptyTitle: 'Nothing being read',
    emptyBody: 'New uploads show here for a minute or so while we read them.',
  ),
  failed(
    apiStatus: 'failed',
    label: 'Failed',
    emptyTitle: 'No failures',
    emptyBody: 'Documents we could not read, or that the accounting system '
        'turned away, show here.',
  ),
  published(
    apiStatus: 'synced',
    label: 'Published',
    emptyTitle: 'Nothing published yet',
    emptyBody: 'Receipts sent to your accounting system show here.',
  );

  const ReceiptInboxTab({
    required this.apiStatus,
    required this.label,
    required this.emptyTitle,
    required this.emptyBody,
  });

  final String apiStatus;
  final String label;
  final String emptyTitle;
  final String emptyBody;

  /// Server sort key; published is newest receipt date first.
  String get sort => this == published ? 'date_desc' : 'uploaded_desc';

  int? countFrom(ReceiptStats stats) => switch (this) {
        toReview => stats.toReview,
        ready => stats.ready,
        processing => stats.processing,
        failed => stats.failed,
        published => null,
      };
}

class ReceiptListQuery {
  const ReceiptListQuery({
    required this.tab,
    this.page = 1,
    this.pageSize = defaultPageSize,
    this.search = '',
  });

  static const int defaultPageSize = 25;

  final ReceiptInboxTab tab;
  final int page;
  final int pageSize;
  final String search;
}

class ReceiptPage {
  const ReceiptPage({
    required this.items,
    required this.total,
    required this.page,
    required this.totalPages,
  });

  final List<ReceiptSummary> items;
  final int total;
  final int page;
  final int totalPages;

  bool get hasMore => page < totalPages;
}

/// `GET /api/receipts/stats`.
class ReceiptStats {
  const ReceiptStats({
    this.toReview = 0,
    this.ready = 0,
    this.processing = 0,
    this.failed = 0,
    this.publishedThisMonth = 0,
  });

  final int toReview;
  final int ready;
  final int processing;
  final int failed;
  final int publishedThisMonth;
}
