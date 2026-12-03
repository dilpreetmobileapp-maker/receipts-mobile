import '../../../../shared/domain/entitlements.dart';
import '../../../../shared/domain/user_role.dart';

/// Receipts service view of the user (`GET /api/me`).
class ReceiptsProfile {
  const ReceiptsProfile({
    required this.email,
    required this.userId,
    required this.role,
    required this.isSuperadmin,
    required this.entitlements,
    this.displayName,
    this.quota,
  });

  final String email;

  /// Public user id (differs from the SSO numeric id).
  final String userId;
  final UserRole role;
  final bool isSuperadmin;
  final String? displayName;
  final Entitlements entitlements;

  /// Plan usage, when the service reports it.
  final Map<String, dynamic>? quota;

  bool get canUpload => entitlements.aiExtraction && !isSuperadmin;
}
