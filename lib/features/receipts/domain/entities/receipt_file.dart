/// A local file selected for upload.
class ReceiptFile {
  const ReceiptFile({
    required this.path,
    required this.name,
    required this.sizeBytes,
  });

  final String path;
  final String name;
  final int sizeBytes;

  /// Lower-case extension including the dot, e.g. `.pdf`.
  String get extension {
    final dot = name.lastIndexOf('.');
    return dot < 0 ? '' : name.substring(dot).toLowerCase();
  }

  bool get isPdf => extension == '.pdf';
}

enum UploadChannel {
  manual('manual'),
  quickDrop('quick_drop');

  const UploadChannel(this.apiValue);

  final String apiValue;
}
