import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import 'api_headers.dart';
import 'workspace_store.dart';

/// Attaches `X-Workspace-Id` (selected company `public_id`) to receipts calls.
class WorkspaceInterceptor extends Interceptor {
  WorkspaceInterceptor(this._store);

  final WorkspaceStore _store;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    if (options.extra[RequestFlags.skipWorkspace] != true) {
      final id = _store.id;
      if (id != null && id.isNotEmpty) {
        options.headers[ApiHeaders.workspaceId] = id;
        if (kDebugMode && options.path.contains('/api/upload')) {
          debugPrint('[upload] ${ApiHeaders.workspaceId}=$id');
        }
      } else if (kDebugMode && options.path.contains('/api/upload')) {
        debugPrint('[upload] ${ApiHeaders.workspaceId} missing — no company selected');
      }
    }
    handler.next(options);
  }
}
