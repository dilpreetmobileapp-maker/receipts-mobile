import '../../errors/exceptions.dart';

typedef JsonMap = Map<String, dynamic>;

/// Defensive readers for API payloads.
extension JsonMapX on JsonMap {
  String requireString(String key) {
    final value = this[key];
    if (value is String && value.isNotEmpty) return value;
    throw ApiException(
      type: ApiErrorType.invalidResponse,
      message: 'Missing "$key" in server response.',
    );
  }

  /// Reads an identifier that the API may send as a string or a number.
  String requireId(String key) {
    final value = this[key];
    if (value is String && value.isNotEmpty) return value;
    if (value is num) return value.toString();
    throw ApiException(
      type: ApiErrorType.invalidResponse,
      message: 'Missing "$key" in server response.',
    );
  }

  String? optString(String key) {
    final value = this[key];
    return value is String ? value : null;
  }

  bool optBool(String key, {bool fallback = false}) {
    final value = this[key];
    return value is bool ? value : fallback;
  }

  int? optInt(String key) {
    final value = this[key];
    return value is num ? value.toInt() : null;
  }

  num? optNum(String key) {
    final value = this[key];
    return value is num ? value : null;
  }

  /// Like [optNum] but also accepts numeric strings such as `"12.50"`.
  num? optNumLoose(String key) {
    final value = this[key];
    if (value is num) return value;
    if (value is String) return num.tryParse(value.trim());
    return null;
  }

  List<String> optStringList(String key) {
    final value = this[key];
    if (value is! List) return const [];
    return value
        .where((e) => e != null)
        .map((e) => e.toString())
        .toList(growable: false);
  }

  DateTime? optDateTime(String key) {
    final value = this[key];
    return value is String ? DateTime.tryParse(value) : null;
  }

  JsonMap optMap(String key) {
    final value = this[key];
    return value is Map ? Map<String, dynamic>.from(value) : <String, dynamic>{};
  }

  List<JsonMap> optMapList(String key) {
    final value = this[key];
    if (value is! List) return const [];
    return value
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList(growable: false);
  }
}

/// Casts a response body to [JsonMap] or throws an invalid-response error.
JsonMap asJsonMap(Object? body) {
  if (body is Map) return Map<String, dynamic>.from(body);
  throw const ApiException(
    type: ApiErrorType.invalidResponse,
    message: 'We received an unexpected response.',
  );
}
