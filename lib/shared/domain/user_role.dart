enum UserRole {
  user,
  admin,
  superadmin;

  static UserRole fromApi(String? value) {
    return switch (value?.toLowerCase()) {
      'admin' => UserRole.admin,
      'superadmin' => UserRole.superadmin,
      _ => UserRole.user,
    };
  }

  /// Superadmin accounts are blocked from operational actions (e.g. upload).
  bool get canPerformOperationalActions => this != UserRole.superadmin;
}
