import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../../../core/network/api_endpoints.dart';
import '../../../../core/network/api_headers.dart';
import '../../domain/entities/receipt_file.dart';
import '../../domain/entities/receipt_inbox.dart';
import '../../domain/entities/receipt_record.dart';
import '../../domain/entities/receipt_status.dart';
import '../../domain/entities/receipts_profile.dart';
import '../../domain/repositories/receipts_repository.dart';
import '../models/receipt_models.dart';

/// FinanceBee Receipts API (`https://receipts.financebee.co.uk`).
abstract interface class ReceiptsRemoteDataSource {
  /// `GET /api/workspaces` — companies the signed-in user can use.
  Future<WorkspaceCatalog> listWorkspaces();

  Future<ReceiptsProfile> getProfile();

  Future<ReceiptUploadResult> upload(
    ReceiptFile file, {
    required UploadChannel channel,
    ProgressCallback? onSendProgress,
    CancelToken? cancelToken,
  });

  /// At most [maxBatchSize] ids per call.
  Future<List<ReceiptStatusInfo>> batchStatus(List<String> ids);

  Future<ReceiptPage> listReceipts(ReceiptListQuery query);

  Future<ReceiptStats> getStats();

  Future<ReceiptDetail> getReceipt(String id);

  Future<ReceiptFileContent> getReceiptFile(String id);

  Future<void> deleteReceipt(String id);

  Future<void> reExtract(String id);

  static const int maxBatchSize = 200;
}

class ReceiptsRemoteDataSourceImpl implements ReceiptsRemoteDataSource {
  const ReceiptsRemoteDataSourceImpl(this._dio, {required this.uploadTimeout});

  final Dio _dio;
  final Duration uploadTimeout;

  static const String _fileField = 'file';

  @override
  Future<WorkspaceCatalog> listWorkspaces() async {
    final response = await _dio.get<dynamic>(
      ReceiptsEndpoints.workspaces,
      options: Options(extra: const {RequestFlags.skipWorkspace: true}),
    );
    var workspaces = ReceiptModels.workspacesFromJson(response.data);
    var activeId = ReceiptModels.activeCompanyIdFromJson(response.data);

    // Website also exposes companies on GET /api/me → company_switcher.
    if (workspaces.isEmpty) {
      try {
        final me = await _dio.get<dynamic>(ReceiptsEndpoints.me);
        final switcher = ReceiptModels.companySwitcherFromJson(me.data);
        if (switcher.workspaces.isNotEmpty) {
          workspaces = switcher.workspaces;
          activeId = switcher.activeCompanyId ?? activeId;
        }
      } on DioException {
        // Keep the empty /workspaces result.
      }
    }

    if (kDebugMode) {
      final keys = response.data is Map
          ? (response.data as Map).keys.join(',')
          : response.data.runtimeType.toString();
      debugPrint(
        '[workspaces] keys=$keys count=${workspaces.length} '
        'ids=${workspaces.map((w) => w.publicId).join(',')}',
      );
    }
    return WorkspaceCatalog(workspaces, activeCompanyId: activeId);
  }

  @override
  Future<ReceiptsProfile> getProfile() async {
    final response = await _dio.get<dynamic>(ReceiptsEndpoints.me);
    return ReceiptModels.profileFromJson(response.data);
  }

  @override
  Future<ReceiptUploadResult> upload(
    ReceiptFile file, {
    required UploadChannel channel,
    ProgressCallback? onSendProgress,
    CancelToken? cancelToken,
  }) async {
    final form = FormData.fromMap({
      _fileField: await MultipartFile.fromFile(
        file.path,
        filename: file.name,
        contentType: MultipartFile.lookupMediaType(file.name),
      ),
    });
    final response = await _dio.post<dynamic>(
      ReceiptsEndpoints.upload,
      queryParameters: {'channel': channel.apiValue},
      data: form,
      options: Options(sendTimeout: uploadTimeout, receiveTimeout: uploadTimeout),
      onSendProgress: onSendProgress,
      cancelToken: cancelToken,
    );
    return ReceiptModels.uploadResultFromJson(response.data);
  }

  @override
  Future<List<ReceiptStatusInfo>> batchStatus(List<String> ids) async {
    final response = await _dio.post<dynamic>(
      ReceiptsEndpoints.batchStatus,
      data: {'ids': ids},
      options: Options(contentType: Headers.jsonContentType),
    );
    return ReceiptModels.statusesFromJson(response.data);
  }

  @override
  Future<ReceiptPage> listReceipts(ReceiptListQuery query) async {
    final response = await _dio.get<dynamic>(
      ReceiptsEndpoints.receipts,
      queryParameters: ReceiptModels.listQueryParameters(query),
    );
    return ReceiptModels.pageFromJson(response.data, requestedPage: query.page);
  }

  @override
  Future<ReceiptStats> getStats() async {
    final response = await _dio.get<dynamic>(ReceiptsEndpoints.stats);
    return ReceiptModels.statsFromJson(response.data);
  }

  @override
  Future<ReceiptDetail> getReceipt(String id) async {
    final response = await _dio.get<dynamic>(ReceiptsEndpoints.receipt(id));
    return ReceiptModels.detailFromJson(response.data);
  }

  @override
  Future<ReceiptFileContent> getReceiptFile(String id) async {
    final response = await _dio.get<List<int>>(
      ReceiptsEndpoints.receiptFile(id),
      options: Options(
        responseType: ResponseType.bytes,
        receiveTimeout: uploadTimeout,
      ),
    );
    final bytes = response.data ?? const <int>[];
    return ReceiptFileContent(
      bytes: bytes is Uint8List ? bytes : Uint8List.fromList(bytes),
      contentType: response.headers.value(Headers.contentTypeHeader),
    );
  }

  @override
  Future<void> deleteReceipt(String id) async {
    await _dio.delete<dynamic>(ReceiptsEndpoints.receipt(id));
  }

  @override
  Future<void> reExtract(String id) async {
    await _dio.post<dynamic>(
      ReceiptsEndpoints.reExtract(id),
      queryParameters: const {'force': 'true'},
    );
  }
}
