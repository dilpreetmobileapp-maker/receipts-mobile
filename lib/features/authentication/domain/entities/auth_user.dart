import '../../../../shared/domain/entitlements.dart';
import '../../../../shared/domain/user_role.dart';

/// Signed-in user as returned by SSO `GET /auth/me` (or `/auth/verify`).
class AuthUser {
  const AuthUser({
    required this.id,
    required this.email,
    this.fullName,
    this.plan,
    this.planName,
    this.planStatus,
    this.planExpiresAt,
    this.role = UserRole.user,
    this.planDegraded = false,
    this.isPasswordSet = true,
    this.entitlements = const Entitlements(),
    this.earlyAccess = const [],
  });

  final String id;
  final String email;
  final String? fullName;
  final String? plan;
  final String? planName;
  final String? planStatus;
  final DateTime? planExpiresAt;
  final UserRole role;
  final bool planDegraded;
  final bool isPasswordSet;
  final Entitlements entitlements;
  final List<String> earlyAccess;

  String get displayName {
    final name = fullName?.trim();
    if (name != null && name.isNotEmpty) return name;
    return email.split('@').first;
  }

  String get firstName => displayName.split(' ').first;

  bool get canUploadReceipts =>
      entitlements.aiExtraction && role.canPerformOperationalActions;
}
