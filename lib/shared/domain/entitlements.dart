/// Plan entitlements shared by SSO (`/auth/me`) and Receipts (`/api/me`).
class Entitlements {
  const Entitlements({
    this.aiExtraction = false,
    this.maxFileMb,
    this.raw = const {},
  });

  factory Entitlements.fromJson(Map<String, dynamic> json) {
    final maxFile = json['max_file_mb'];
    return Entitlements(
      aiExtraction: json['ai_extraction'] == true,
      maxFileMb: maxFile is num ? maxFile : null,
      raw: Map.unmodifiable(json),
    );
  }

  static const int defaultMaxFileMb = 5;
  static const int _bytesPerMb = 1024 * 1024;

  /// Required for `POST /api/upload`.
  final bool aiExtraction;
  final num? maxFileMb;
  final Map<String, dynamic> raw;

  num get effectiveMaxFileMb => maxFileMb ?? defaultMaxFileMb;
  int get maxFileBytes => (effectiveMaxFileMb * _bytesPerMb).floor();
}
