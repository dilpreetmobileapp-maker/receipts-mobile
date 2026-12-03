import '../../../../core/utils/extensions/json_extensions.dart';
import '../../../../shared/domain/entitlements.dart';
import '../../../../shared/domain/user_role.dart';
import '../../domain/entities/receipt_inbox.dart';
import '../../domain/entities/receipt_record.dart';
import '../../domain/entities/receipt_status.dart';
import '../../domain/entities/receipts_profile.dart';
import '../../domain/entities/workspace.dart';

abstract final class ReceiptModels {
  /// Parses both the "processing" and the "duplicate" upload bodies.
  static ReceiptUploadResult uploadResultFromJson(Object? body) {
    final json = asJsonMap(body);
    final isDuplicate = json.optBool('duplicate');
    final meta = json.optMap('meta');
    return ReceiptUploadResult(
      receiptId: json.requireId('receipt_id'),
      isDuplicate: isDuplicate,
      status: isDuplicate
          ? ReceiptProcessingStatus.unknown
          : ReceiptProcessingStatus.fromApi(json.optString('status')),
      message: json.optString('message'),
      reextractRecommended: meta.optBool('reextract_recommended'),
    );
  }

  static List<ReceiptStatusInfo> statusesFromJson(Object? body) {
    return asJsonMap(body)
        .optMapList('receipts')
        .map(_statusFromJson)
        .toList(growable: false);
  }

  static ReceiptStatusInfo _statusFromJson(JsonMap json) {
    final receiptId = json['receipt_id'];
    return ReceiptStatusInfo(
      id: json.requireId('id'),
      found: json.optBool('found'),
      receiptId: receiptId?.toString(),
      status: ReceiptProcessingStatus.fromApi(json.optString('status')),
      ingestStatus: json.optString('ingest_status'),
      ingestChannel: json.optString('ingest_channel'),
      xeroBillId: json['xero_bill_id']?.toString(),
    );
  }

  static Map<String, String> listQueryParameters(ReceiptListQuery query) {
    final search = query.search.trim();
    return {
      'page': '${query.page}',
      'page_size': '${query.pageSize}',
      'status': query.tab.apiStatus,
      'sort': query.tab.sort,
      if (search.isNotEmpty) 'q': search,
    };
  }

  static ReceiptPage pageFromJson(Object? body, {required int requestedPage}) {
    final json = asJsonMap(body);
    final items = json
        .optMapList('receipts')
        .map(summaryFromJson)
        .toList(growable: false);
    final totalPages = json.optInt('total_pages') ?? 1;
    return ReceiptPage(
      items: items,
      total: json.optInt('total') ?? items.length,
      page: json.optInt('page') ?? requestedPage,
      totalPages: totalPages < 1 ? 1 : totalPages,
    );
  }

  static ReceiptSummary summaryFromJson(JsonMap json) {
    final id = json['id'] ?? json['public_id'];
    return ReceiptSummary(
      id: id == null ? json.requireId('public_id') : id.toString(),
      status: ReceiptProcessingStatus.fromApi(json.optString('status')),
      originalName: json.optString('original_name') ?? json.optString('filename'),
      vendor: json.optString('vendor'),
      reference: json['reference']?.toString(),
      receiptDate: json.optDateTime('receipt_date'),
      total: json.optNumLoose('total'),
      tax: json.optNumLoose('tax'),
      currency: (json.optString('currency') ?? 'GBP').toUpperCase(),
      ingestStatus: json.optString('ingest_status'),
      ingestChannel: json.optString('ingest_channel'),
      attentionStatus: json.optString('attention_status'),
      inboxIssues: json.optStringList('inbox_issues'),
      inboxAccounts: json.optStringList('inbox_accounts'),
      pushFailureReason: json.optString('push_failure_reason'),
      ingestError: json.optString('ingest_error'),
      autoPushSkipReason: json.optString('auto_push_skip_reason'),
      uploadedAt: json.optDateTime('uploaded_at'),
    );
  }

  static ReceiptDetail detailFromJson(Object? body) {
    final json = asJsonMap(body);
    return ReceiptDetail(
      summary: summaryFromJson(json),
      dueDate: json.optDateTime('due_date'),
      totalNet: json.optNumLoose('total_net'),
      taxRate: json.optNumLoose('tax_rate'),
      supplierAddress: json.optString('supplier_address'),
      supplierVatNumber: json.optString('supplier_vat_number'),
      xeroBillId: json['xero_bill_id']?.toString(),
      lineItems: json
          .optMapList('line_items')
          .map(_lineFromJson)
          .toList(growable: false),
    );
  }

  static ReceiptLineItem _lineFromJson(JsonMap json) {
    final quantity = json.optNumLoose('qty') ?? json.optNumLoose('quantity');
    final account = json.optString('account_code') ??
        json.optString('xero_account_code');
    return ReceiptLineItem(
      description: json.optString('description'),
      quantity: quantity != null && quantity > 0 ? quantity : 1,
      unitAmount:
          json.optNumLoose('amount') ?? json.optNumLoose('unit_amount') ?? 0,
      accountCode: account == null || account.isEmpty ? null : account,
    );
  }

  static ReceiptStats statsFromJson(Object? body) {
    final json = asJsonMap(body);
    int count(String key) => json.optNumLoose(key)?.toInt() ?? 0;
    return ReceiptStats(
      toReview: count('to_review'),
      ready: count('ready'),
      processing: count('processing'),
      failed: count('failed'),
      publishedThisMonth: count('published_this_month'),
    );
  }

  static ReceiptsProfile profileFromJson(Object? body) {
    final json = asJsonMap(body);
    final quota = json['quota'];
    return ReceiptsProfile(
      email: json.requireString('email'),
      userId: json.requireId('user_id'),
      role: UserRole.fromApi(json.optString('role')),
      isSuperadmin: json.optBool('is_superadmin'),
      displayName: json.optString('display_name'),
      entitlements: Entitlements.fromJson(json.optMap('entitlements')),
      quota: quota is Map ? Map<String, dynamic>.from(quota) : null,
    );
  }

  /// `GET /api/workspaces` response.
  ///
  /// Website shape: `{ companies: [{ id, name, is_active }], active_company_id }`
  /// Also supports: `{ workspaces: [{ public_id, name }] }` or a bare list.
  static List<Workspace> workspacesFromJson(Object? body) {
    final rows = _workspaceRows(body);
    return [
      for (final row in rows)
        if (_workspaceFromJson(row) case final workspace?) workspace,
    ];
  }

  /// Website `active_company_id` (used as the default selection).
  static String? activeCompanyIdFromJson(Object? body) {
    if (body is! Map) return null;
    return _idValue(asJsonMap(body)['active_company_id']);
  }

  /// `GET /api/me` → `company_switcher` (same fields as listCompanies).
  static ({List<Workspace> workspaces, String? activeCompanyId})
      companySwitcherFromJson(Object? body) {
    if (body is! Map) {
      return (workspaces: const <Workspace>[], activeCompanyId: null);
    }
    final json = asJsonMap(body);
    final switcher = json['company_switcher'];
    final source = switcher is Map ? switcher : json;
    return (
      workspaces: workspacesFromJson(source),
      activeCompanyId: activeCompanyIdFromJson(source),
    );
  }

  static List<JsonMap> _workspaceRows(Object? body) {
    if (body is List) {
      return [
        for (final item in body)
          if (item is Map) Map<String, dynamic>.from(item),
      ];
    }
    if (body is! Map) return const [];

    final json = asJsonMap(body);
    // Website uses `companies`; Balwinder note used `workspaces`.
    for (final key in const ['companies', 'workspaces', 'items', 'data']) {
      final candidate = json.optMapList(key);
      if (candidate.isNotEmpty) return candidate;
    }

    // Nested: `{ data: { companies: [...] } }`
    final nested = json['data'];
    if (nested is Map) {
      final nestedMap = Map<String, dynamic>.from(nested);
      for (final key in const ['companies', 'workspaces', 'items']) {
        final candidate = nestedMap.optMapList(key);
        if (candidate.isNotEmpty) return candidate;
      }
    }

    // Single company object.
    if (json.containsKey('public_id') ||
        json.containsKey('id') ||
        json.containsKey('company_name')) {
      return [json];
    }
    return const [];
  }

  static Workspace? _workspaceFromJson(JsonMap json) {
    // Website: `id`. API notes: `public_id`. Accept string or number.
    final publicId = _idValue(json['public_id']) ?? _idValue(json['id']);
    if (publicId == null) return null;
    final name = _stringValue(json['name']) ??
        _stringValue(json['company_name']) ??
        _stringValue(json['display_name']) ??
        _stringValue(json['organisation_name']) ??
        _stringValue(json['organization_name']) ??
        'Company';
    return Workspace(
      publicId: publicId,
      name: name.trim().isEmpty ? 'Company' : name.trim(),
      isDefault: json.optBool('is_default') ||
          json.optBool('default') ||
          json.optBool('is_active'),
    );
  }

  static String? _idValue(Object? value) {
    if (value is String) {
      final trimmed = value.trim();
      return trimmed.isEmpty ? null : trimmed;
    }
    if (value is num) return value.toString();
    return null;
  }

  static String? _stringValue(Object? value) {
    if (value is String) return value;
    if (value is num) return value.toString();
    return null;
  }
}
