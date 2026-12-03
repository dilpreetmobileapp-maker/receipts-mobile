import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

class FakeReply {
  const FakeReply(this.status, [this.body, this.headers = const {}]);

  final int status;
  final Object? body;
  final Map<String, String> headers;
}

typedef FakeHandler = FakeReply Function(RequestOptions request);

/// In-memory HTTP backend keyed by `"METHOD /path"`.
class FakeApiAdapter implements HttpClientAdapter {
  FakeApiAdapter([Map<String, FakeHandler>? routes]) : routes = routes ?? {};

  final Map<String, FakeHandler> routes;
  final List<RequestOptions> requests = [];

  void on(String method, String path, FakeHandler handler) {
    routes['$method $path'] = handler;
  }

  List<RequestOptions> calls(String method, String path) => requests
      .where((r) => r.method == method && r.uri.path == path)
      .toList(growable: false);

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    if (requestStream != null) await requestStream.drain<void>();
    requests.add(options);
    final handler = routes['${options.method} ${options.uri.path}'];
    final reply = handler?.call(options) ??
        const FakeReply(404, {'detail': 'Not Found'});
    return ResponseBody.fromString(
      jsonEncode(reply.body ?? {}),
      reply.status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
        for (final entry in reply.headers.entries)
          entry.key.toLowerCase(): [entry.value],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

String? bearerOf(RequestOptions request) {
  final value = request.headers['Authorization'] as String?;
  return value?.replaceFirst('Bearer ', '');
}

/// Sample payloads taken from the API contract.
abstract final class FakePayloads {
  static Map<String, Object?> token(String token) => {
        'ok': true,
        'access_token': token,
        'token_type': 'bearer',
        'expires_in': 3600,
      };

  static Map<String, Object?> ssoUser({
    bool aiExtraction = true,
    String role = 'user',
  }) =>
      {
        'user_id': 42,
        'email': 'jane@financebee.co.uk',
        'full_name': 'Jane Doe',
        'plan': 'pro',
        'plan_name': 'Pro',
        'plan_status': 'active',
        'plan_expires_at': null,
        'entitlements': {'ai_extraction': aiExtraction},
        'role': role,
        'plan_degraded': false,
        'is_password_set': true,
        'early_access': <String>[],
      };

  static Map<String, Object?> receiptsProfile({
    bool aiExtraction = true,
    bool isSuperadmin = false,
  }) =>
      {
        'email': 'jane@financebee.co.uk',
        'user_id': 'usr_abc123',
        'role': isSuperadmin ? 'superadmin' : 'user',
        'is_superadmin': isSuperadmin,
        'display_name': 'Jane Doe',
        'entitlements': {'ai_extraction': aiExtraction, 'max_file_mb': 5},
        'quota': null,
      };

  static Map<String, Object?> connectionHealth({
    bool connected = false,
    bool needsReconnect = false,
    bool transient = false,
    String? provider,
    String? companyName,
  }) =>
      {
        'connected': connected,
        'needs_reconnect': needsReconnect,
        'transient': transient,
        'provider': provider,
        'company_name': companyName,
      };

  static Map<String, Object?> receipt({
    String id = 'rcpt_1',
    String status = 'extracted',
    String? vendor = 'Tesco Stores',
    Object? total = '42.50',
    List<String> issues = const [],
  }) =>
      {
        'id': id,
        'status': status,
        'original_name': '$id.jpg',
        'vendor': vendor,
        'reference': 'INV-$id',
        'receipt_date': '2026-03-04',
        'total': total,
        'tax': '7.08',
        'currency': 'gbp',
        'ingest_status': 'extracted',
        'ingest_channel': 'quick_drop',
        'inbox_issues': issues,
        'uploaded_at': '2026-03-04T10:15:00Z',
      };

  static Map<String, Object?> receiptsPage(
    List<Map<String, Object?>> receipts, {
    int page = 1,
    int totalPages = 1,
    int? total,
  }) =>
      {
        'receipts': receipts,
        'total': total ?? receipts.length,
        'page': page,
        'total_pages': totalPages,
      };

  static Map<String, Object?> receiptStats({
    int toReview = 1,
    int ready = 2,
    int processing = 0,
    int failed = 0,
    int publishedThisMonth = 3,
  }) =>
      {
        'to_review': toReview,
        'ready': ready,
        'processing': processing,
        'failed': failed,
        'published_this_month': publishedThisMonth,
      };
}
