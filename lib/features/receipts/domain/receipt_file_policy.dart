import '../../../core/errors/failures.dart';
import 'entities/receipt_file.dart';

/// Client-side mirror of the Receipts upload rules, so obviously invalid
/// files are rejected before using bandwidth.
abstract final class ReceiptFilePolicy {
  static const List<String> allowedExtensions = [
    '.jpg',
    '.jpeg',
    '.png',
    '.gif',
    '.bmp',
    '.webp',
    '.pdf',
    '.tiff',
  ];

  /// Extensions without the dot, for file pickers.
  static List<String> get pickerExtensions =>
      allowedExtensions.map((e) => e.substring(1)).toList(growable: false);

  /// Bytes needed by [matchesSignature].
  static const int signatureLength = 12;

  static const String unsupportedType = 'Unsupported file type. Use image or PDF.';
  static const String contentMismatch =
      'File content does not match its extension.';

  static ValidationFailure? validate(ReceiptFile file, {required int maxBytes}) {
    if (!allowedExtensions.contains(file.extension)) {
      return const ValidationFailure(unsupportedType);
    }
    if (file.sizeBytes <= 0) {
      return const ValidationFailure('This file is empty.');
    }
    if (file.sizeBytes > maxBytes) {
      return ValidationFailure(
        'This file is ${formatBytes(file.sizeBytes)}. '
        'Your plan allows up to ${formatBytes(maxBytes)} per file.',
      );
    }
    return null;
  }

  /// Checks the file's leading bytes against its extension.
  static bool matchesSignature(String extension, List<int> header) {
    bool startsWith(List<int> magic, [int offset = 0]) {
      if (header.length < offset + magic.length) return false;
      for (var i = 0; i < magic.length; i++) {
        if (header[offset + i] != magic[i]) return false;
      }
      return true;
    }

    return switch (extension) {
      '.jpg' || '.jpeg' => startsWith(const [0xFF, 0xD8, 0xFF]),
      '.png' => startsWith(const [0x89, 0x50, 0x4E, 0x47]),
      '.gif' => startsWith('GIF8'.codeUnits),
      '.bmp' => startsWith('BM'.codeUnits),
      '.webp' => startsWith('RIFF'.codeUnits) && startsWith('WEBP'.codeUnits, 8),
      '.pdf' => startsWith('%PDF-'.codeUnits),
      '.tiff' => startsWith(const [0x49, 0x49, 0x2A, 0x00]) ||
          startsWith(const [0x4D, 0x4D, 0x00, 0x2A]),
      _ => false,
    };
  }

  static String formatBytes(int bytes) {
    const kb = 1024;
    const mb = kb * 1024;
    if (bytes >= mb) {
      final value = bytes / mb;
      return '${value.toStringAsFixed(value >= 10 ? 0 : 1)} MB';
    }
    if (bytes >= kb) return '${(bytes / kb).round()} KB';
    return '$bytes B';
  }
}
