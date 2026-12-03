import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../domain/entities/receipt_file.dart';
import '../../domain/receipt_file_policy.dart';

enum ReceiptSource { camera, gallery, files }

/// The user refused camera or photo access for [source].
class MediaPermissionDenied implements Exception {
  const MediaPermissionDenied(this.source, {required this.permanently});

  final ReceiptSource source;

  /// The OS will not ask again; access can only be granted in Settings.
  final bool permanently;
}

/// How the current OS permission status should be handled.
enum MediaAccessDecision {
  /// "While using the app", "Only this time", "Allow", or limited photos.
  allow,

  /// Never asked, or soft-denied — show the system dialog.
  ask,

  /// Permanently denied / restricted — only Settings can fix it.
  blocked,
}

/// Maps [PermissionStatus] to a decision. Pure helper for tests.
MediaAccessDecision mediaAccessDecision(PermissionStatus status) {
  if (status.isGranted || status.isLimited || status.isProvisional) {
    return MediaAccessDecision.allow;
  }
  if (status.isPermanentlyDenied || status.isRestricted) {
    return MediaAccessDecision.blocked;
  }
  return MediaAccessDecision.ask;
}

/// Platform file selection, abstracted so view models stay testable.
abstract interface class ReceiptFilePicker {
  /// Returns an empty list when the user cancels.
  ///
  /// Throws [MediaPermissionDenied] when camera or photo access is refused.
  Future<List<ReceiptFile>> pick(ReceiptSource source);

  /// Opens this app's page in the system Settings.
  Future<void> openSettings();
}

class DeviceReceiptFilePicker implements ReceiptFilePicker {
  DeviceReceiptFilePicker({ImagePicker? imagePicker})
      : _imagePicker = imagePicker ?? ImagePicker();

  final ImagePicker _imagePicker;

  // Re-encoding keeps phone photos as JPEG and well under plan size caps.
  static const int _imageQuality = 85;
  static const double _maxImageDimension = 2400;
  static const int _galleryLimit = 10;

  @override
  Future<List<ReceiptFile>> pick(ReceiptSource source) async {
    return switch (source) {
      ReceiptSource.camera => _fromCamera(),
      ReceiptSource.gallery => _fromGallery(),
      ReceiptSource.files => _fromFiles(),
    };
  }

  @override
  Future<void> openSettings() => openAppSettings();

  Future<List<ReceiptFile>> _fromCamera() async {
    // iOS must ask for camera. On Android we intentionally do not: declaring
    // CAMERA makes image_picker require a runtime grant, and "Only this time"
    // stays valid for the whole process (plus a short grace after kill), so
    // close/reopen often opens the camera with no dialog. Without CAMERA in
    // the manifest, the system camera app is used and that sticky grant is gone.
    if (Platform.isIOS) {
      await _ensureAccess(Permission.camera, ReceiptSource.camera);
    }
    try {
      final photo = await _imagePicker.pickImage(
        source: ImageSource.camera,
        imageQuality: _imageQuality,
        maxWidth: _maxImageDimension,
        maxHeight: _maxImageDimension,
        requestFullMetadata: false,
      );
      return photo == null ? const [] : [await _fromXFile(photo)];
    } on PlatformException catch (e) {
      throw _mapPickerException(e, ReceiptSource.camera);
    }
  }

  Future<List<ReceiptFile>> _fromGallery() async {
    await _ensureMediaAccess(ReceiptSource.gallery);
    try {
      final images = await _imagePicker.pickMultiImage(
        imageQuality: _imageQuality,
        maxWidth: _maxImageDimension,
        maxHeight: _maxImageDimension,
        limit: _galleryLimit,
        requestFullMetadata: false,
      );
      return Future.wait(images.map(_fromXFile));
    } on PlatformException catch (e) {
      throw _mapPickerException(e, ReceiptSource.gallery);
    }
  }

  Future<List<ReceiptFile>> _fromFiles() async {
    // System document picker — no photos/storage permission on modern OS.
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ReceiptFilePolicy.pickerExtensions,
      allowMultiple: true,
    );
    if (result == null) return const [];
    return [
      for (final file in result.files)
        if (file.path != null)
          ReceiptFile(path: file.path!, name: file.name, sizeBytes: file.size),
    ];
  }

  /// iOS camera (and similar): honour Allow / Don't allow.
  Future<void> _ensureAccess(Permission permission, ReceiptSource source) async {
    // Always call request() — on Android a bare status check cannot tell
    // "never asked" from "denied", and request() is a no-op when already granted.
    final status = await permission.request();
    switch (mediaAccessDecision(status)) {
      case MediaAccessDecision.allow:
        return;
      case MediaAccessDecision.blocked:
        throw MediaPermissionDenied(source, permanently: true);
      case MediaAccessDecision.ask:
        // Soft deny. iOS will not ask again — send to Settings.
        throw MediaPermissionDenied(
          source,
          permanently: Platform.isIOS,
        );
    }
  }

  Future<void> _ensureMediaAccess(ReceiptSource source) async {
    // Always request on the first check so Android "Ask every time" / revoke
    // is picked up; request() shows no dialog when still granted.
    var status = await Permission.photos.request();
    var decision = mediaAccessDecision(status);

    // Android 12 and below: READ_MEDIA_IMAGES is not used; fall back to storage.
    if (Platform.isAndroid && decision != MediaAccessDecision.allow) {
      final storage = await Permission.storage.request();
      if (mediaAccessDecision(storage) == MediaAccessDecision.allow) {
        return;
      }
      decision = mediaAccessDecision(storage);
      status = storage;
    }

    switch (decision) {
      case MediaAccessDecision.allow:
        return;
      case MediaAccessDecision.blocked:
        throw MediaPermissionDenied(source, permanently: true);
      case MediaAccessDecision.ask:
        throw MediaPermissionDenied(
          source,
          permanently: Platform.isIOS,
        );
    }
  }

  Object _mapPickerException(PlatformException error, ReceiptSource source) {
    final code = error.code.toLowerCase();
    final message = (error.message ?? '').toLowerCase();
    final looksLikePermission = code.contains('access') ||
        code.contains('permission') ||
        code.contains('denied') ||
        message.contains('access') ||
        message.contains('permission') ||
        message.contains('denied');
    if (!looksLikePermission) return error;
    return MediaPermissionDenied(source, permanently: true);
  }

  Future<ReceiptFile> _fromXFile(XFile file) async {
    return ReceiptFile(
      path: file.path,
      name: file.name,
      sizeBytes: await file.length(),
    );
  }
}
