import 'package:dio/dio.dart';

import '../errors/exceptions.dart';

/// Converts a [DioException] into an [ApiException], reading the FastAPI
/// `detail` payload (string, `{error, message}` object, or validation list).
abstract final class ApiErrorParser {
  static ApiException parse(DioException error) {
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.transformTimeout:
        return const ApiException(
          type: ApiErrorType.timeout,
          message: 'The request timed out. Please try again.',
        );
      case DioExceptionType.connectionError:
        return const ApiException(
          type: ApiErrorType.network,
          message: 'No internet connection. Check your network and try again.',
        );
      case DioExceptionType.cancel:
        return const ApiException(
          type: ApiErrorType.cancelled,
          message: 'Request cancelled.',
        );
      case DioExceptionType.badCertificate:
        return const ApiException(
          type: ApiErrorType.network,
          message: 'A secure connection could not be established.',
        );
      case DioExceptionType.badResponse:
      case DioExceptionType.unknown:
        break;
    }

    final response = error.response;
    if (response == null) {
      return const ApiException(
        type: ApiErrorType.network,
        message: 'No internet connection. Check your network and try again.',
      );
    }

    final status = response.statusCode;
    final detail = _readDetail(response.data);
    return ApiException(
      type: _typeFor(status),
      statusCode: status,
      code: detail.code,
      upgradeUrl: detail.upgradeUrl,
      message: detail.message ?? _fallbackMessage(status),
    );
  }

  static ApiErrorType _typeFor(int? status) {
    return switch (status) {
      400 => ApiErrorType.badRequest,
      401 => ApiErrorType.unauthorized,
      403 => ApiErrorType.forbidden,
      404 => ApiErrorType.notFound,
      413 => ApiErrorType.payloadTooLarge,
      422 => ApiErrorType.validation,
      429 => ApiErrorType.tooManyRequests,
      503 => ApiErrorType.serviceUnavailable,
      final int code when code >= 500 => ApiErrorType.server,
      _ => ApiErrorType.unknown,
    };
  }

  static _Detail _readDetail(Object? body) {
    if (body is! Map) return const _Detail();
    final detail = body['detail'];

    if (detail is String) return _Detail(message: detail);

    if (detail is Map) {
      final message = detail['message'] ?? detail['detail'];
      return _Detail(
        message: message is String ? message : null,
        code: detail['error'] as String?,
        upgradeUrl: detail['upgrade_url'] as String?,
      );
    }

    if (detail is List && detail.isNotEmpty && detail.first is Map) {
      final first = detail.first as Map;
      final loc = first['loc'];
      final field = loc is List && loc.isNotEmpty ? loc.last.toString() : null;
      final msg = first['msg']?.toString();
      if (msg == null) return const _Detail();
      return _Detail(
        message: field == null ? msg : '${_capitalise(field)}: $msg',
      );
    }

    return const _Detail();
  }

  static String _fallbackMessage(int? status) {
    return switch (status) {
      401 => 'Your session has ended. Please sign in again.',
      403 => 'You do not have permission to do that.',
      404 => 'The requested resource was not found.',
      413 => 'This file is too large for your plan.',
      429 => 'Too many attempts. Please wait a moment and try again.',
      503 => 'The service is temporarily unavailable. Please try again shortly.',
      final int code when code >= 500 =>
        'Something went wrong on our side. Please try again.',
      _ => 'Something went wrong. Please try again.',
    };
  }

  static String _capitalise(String value) =>
      value.isEmpty ? value : value[0].toUpperCase() + value.substring(1);
}

class _Detail {
  const _Detail({this.message, this.code, this.upgradeUrl});

  final String? message;
  final String? code;
  final String? upgradeUrl;
}
