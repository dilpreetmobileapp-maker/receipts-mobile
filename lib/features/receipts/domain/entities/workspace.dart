/// One company a user can upload and review receipts for.
class Workspace {
  const Workspace({
    required this.publicId,
    required this.name,
    this.isDefault = false,
  });

  /// Value sent as `X-Workspace-Id`.
  final String publicId;
  final String name;
  final bool isDefault;
}
