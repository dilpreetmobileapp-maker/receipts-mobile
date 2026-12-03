import 'package:dio/dio.dart';
import 'package:finance_bee/core/errors/exceptions.dart';
import 'package:finance_bee/core/errors/failure_mapper.dart';
import 'package:finance_bee/core/errors/failures.dart';
import 'package:finance_bee/core/network/api_error_parser.dart';
import 'package:flutter_test/flutter_test.dart';

DioException _error(int status, Object body) {
  final request = RequestOptions(path: '/x');
  return DioException.badResponse(
    statusCode: status,
    requestOptions: request,
    response: Response(requestOptions: request, statusCode: status, data: body),
  );
}

void main() {
  test('reads string detail', () {
    final e = ApiErrorParser.parse(_error(401, {'detail': 'Invalid credentials'}));
    expect(e.type, ApiErrorType.unauthorized);
    expect(e.message, 'Invalid credentials');
  });

  test('reads structured 403 detail with code', () {
    final e = ApiErrorParser.parse(_error(403, {
      'detail': {
        'error': 'email_not_verified',
        'message': 'Please confirm your email before signing in.',
      },
    }));
    expect(e.code, ApiErrorCodes.emailNotVerified);
    expect(e.message, 'Please confirm your email before signing in.');
    expect(FailureMapper.fromApi(e), isA<PermissionFailure>());
  });

  test('maps entitlement_required to EntitlementFailure with upgrade url', () {
    final failure = FailureMapper.map(_error(403, {
      'detail': {
        'error': 'entitlement_required',
        'entitlement': 'ai_extraction',
        'message': 'Your plan does not include AI extraction.',
        'upgrade_url': 'https://financebee.co.uk/pricing',
      },
    }));
    expect(failure, isA<EntitlementFailure>());
    expect(
      (failure as EntitlementFailure).upgradeUrl,
      'https://financebee.co.uk/pricing',
    );
  });

  test('reads first 422 validation message with field name', () {
    final e = ApiErrorParser.parse(_error(422, {
      'detail': [
        {
          'loc': ['body', 'email'],
          'msg': 'value is not a valid email address',
          'type': 'value_error',
        },
      ],
    }));
    expect(e.type, ApiErrorType.validation);
    expect(e.message, 'Email: value is not a valid email address');
  });

  test('503 auth_unavailable is a ServiceUnavailableFailure', () {
    final failure = FailureMapper.map(_error(503, {
      'detail': {'error': 'auth_unavailable', 'message': 'Try again shortly.'},
    }));
    expect(failure, isA<ServiceUnavailableFailure>());
    expect(failure.code, ApiErrorCodes.authUnavailable);
  });
}
