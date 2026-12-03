import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../common/result.dart';
import '../network/api_error_parser.dart';
import 'exceptions.dart';
import 'failures.dart';

abstract final class FailureMapper {
  static Failure map(Object error) {
    if (error is Failure) return error;
    if (error is DioException) return fromApi(ApiErrorParser.parse(error));
    if (error is ApiException) return fromApi(error);
    if (error is FormatException || error is TypeError) {
      return const ServerFailure('We received an unexpected response.');
    }
    return const UnexpectedFailure();
  }

  static Failure fromApi(ApiException e) {
    return switch (e.type) {
      ApiErrorType.network || ApiErrorType.timeout => NetworkFailure(e.message),
      ApiErrorType.cancelled => CancelledFailure(e.message),
      ApiErrorType.unauthorized => AuthFailure(e.message, e.code),
      ApiErrorType.forbidden when e.code == ApiErrorCodes.entitlementRequired =>
        EntitlementFailure(e.message, upgradeUrl: e.upgradeUrl, code: e.code),
      ApiErrorType.forbidden => PermissionFailure(e.message, code: e.code),
      ApiErrorType.badRequest ||
      ApiErrorType.validation ||
      ApiErrorType.payloadTooLarge =>
        ValidationFailure(e.message, code: e.code),
      ApiErrorType.serviceUnavailable || ApiErrorType.tooManyRequests =>
        ServiceUnavailableFailure(e.message, code: e.code),
      ApiErrorType.server ||
      ApiErrorType.invalidResponse ||
      ApiErrorType.notFound =>
        ServerFailure(e.message),
      ApiErrorType.unknown => UnexpectedFailure(e.message),
    };
  }
}

/// Runs [action] and converts any thrown error into a typed [Failure].
Future<Result<T>> guardResult<T>(Future<T> Function() action) async {
  try {
    return Success(await action());
  } catch (error, stackTrace) {
    final isExpected =
        error is DioException || error is ApiException || error is Failure;
    if (kDebugMode && !isExpected) debugPrint('guardResult: $error\n$stackTrace');
    return Error(FailureMapper.map(error));
  }
}
