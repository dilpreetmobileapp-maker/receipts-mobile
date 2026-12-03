import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../../core/common/cancellation.dart';
import '../../../../core/common/result.dart';
import '../../../../core/errors/failures.dart';
import '../../../../shared/domain/entitlements.dart';
import '../../domain/entities/receipt_file.dart';
import '../../domain/entities/receipt_status.dart';
import '../../domain/entities/receipts_profile.dart';
import '../../domain/receipt_file_policy.dart';
import '../../domain/usecases/receipt_usecases.dart';
import '../services/receipt_file_picker.dart';
import '../services/receipts_sync.dart';

enum UploadPhase { queued, uploading, processing, completed, duplicate, failed, cancelled }

enum ProfileState { loading, ready, unavailable }

/// Why uploading is disabled for this account.
class UploadBlock {
  const UploadBlock({
    required this.title,
    required this.message,
    this.offersUpgrade = false,
    this.upgradeUrl,
  });

  final String title;
  final String message;
  final bool offersUpgrade;
  final String? upgradeUrl;
}

class ReceiptUploadItem {
  ReceiptUploadItem._(this.localId, this.file);

  final String localId;
  final ReceiptFile file;

  UploadPhase _phase = UploadPhase.queued;
  double _progress = 0;
  String? _receiptId;
  ReceiptProcessingStatus? _status;
  String? _message;
  bool _canRetry = false;
  bool _pollStopped = false;
  DateTime? _processingSince;
  Cancellation? _cancellation;

  UploadPhase get phase => _phase;
  double get progress => _progress;
  String? get receiptId => _receiptId;
  ReceiptProcessingStatus? get status => _status;
  String? get message => _message;
  bool get canRetry => _canRetry;
  bool get isActive =>
      _phase == UploadPhase.queued || _phase == UploadPhase.uploading;

  bool get _needsStatus {
    if (_pollStopped || _receiptId == null) return false;
    final status = _status;
    return switch (_phase) {
      UploadPhase.processing => true,
      UploadPhase.duplicate => status == null || status.isProcessing,
      _ => false,
    };
  }
}

/// Why a pick did not start, worded for the user.
class PickProblem {
  const PickProblem(this.message, {this.title, this.canOpenSettings = false});

  factory PickProblem._denied(MediaPermissionDenied denial) {
    final (access, use) = switch (denial.source) {
      ReceiptSource.camera => ('camera', 'photograph your receipts'),
      ReceiptSource.gallery => ('photo', 'choose receipt images from your photos'),
      ReceiptSource.files => ('file', 'choose receipt files from your phone'),
    };
    if (!denial.permanently) {
      return PickProblem('FinanceBee needs $access access to $use.');
    }
    final capitalised = '${access[0].toUpperCase()}${access.substring(1)}';
    return PickProblem(
      '$capitalised access is turned off for FinanceBee. '
      'Turn it on in Settings to $use.',
      title: 'Allow $access access',
      canOpenSettings: true,
    );
  }

  final String message;
  final String? title;

  /// Access can only be granted from the system Settings.
  final bool canOpenSettings;
}

/// Picks files, uploads them one at a time and tracks OCR progress.
class ReceiptUploadViewModel extends ChangeNotifier {
  ReceiptUploadViewModel({
    required GetReceiptsProfileUseCase getProfile,
    required UploadReceiptUseCase uploadReceipt,
    required GetReceiptStatusesUseCase getStatuses,
    required ReceiptFilePicker filePicker,
    ReceiptsSync? sync,
    this.pollInterval = const Duration(seconds: 3),
    this.maxProcessingWait = const Duration(minutes: 3),
  })  : _getProfile = getProfile,
        _uploadReceipt = uploadReceipt,
        _getStatuses = getStatuses,
        _filePicker = filePicker,
        _sync = sync;

  final GetReceiptsProfileUseCase _getProfile;
  final UploadReceiptUseCase _uploadReceipt;
  final GetReceiptStatusesUseCase _getStatuses;
  final ReceiptFilePicker _filePicker;
  final ReceiptsSync? _sync;
  final Duration pollInterval;
  final Duration maxProcessingWait;

  static const double _progressStep = 0.02;
  static const String _stillProcessing =
      'Still processing. It will finish in the background.';
  static const String _pickerError =
      'Could not open your camera or files. Check app permissions in Settings.';

  final List<ReceiptUploadItem> _items = [];
  ProfileState _profileState = ProfileState.loading;
  ReceiptsProfile? _profile;
  String? _profileError;
  UploadBlock? _block;
  bool _isPicking = false;
  bool _queueRunning = false;
  bool _isPolling = false;
  bool _disposed = false;
  int _nextId = 0;
  Timer? _pollTimer;

  List<ReceiptUploadItem> get items => List.unmodifiable(_items);
  ProfileState get profileState => _profileState;
  ReceiptsProfile? get profile => _profile;
  String? get profileError => _profileError;
  UploadBlock? get block => _block;
  bool get isPicking => _isPicking;
  bool get canPick => _block == null && !_isPicking;
  bool get hasFinishedItems => _items.any((item) => !item.isActive && !item._needsStatus);

  Entitlements get _entitlements => _profile?.entitlements ?? const Entitlements();

  String get acceptedFilesHint =>
      'JPG, PNG, WEBP, GIF, BMP, TIFF or PDF · up to '
      '${ReceiptFilePolicy.formatBytes(_entitlements.maxFileBytes)} each';

  Future<void> loadProfile() async {
    _profileState = ProfileState.loading;
    _profileError = null;
    _notify();

    final result = await _getProfile();
    if (_disposed) return;
    result.when(
      success: (profile) {
        _profile = profile;
        _profileState = ProfileState.ready;
        _block = _blockFor(profile);
      },
      onFailure: (failure) {
        _profileState = ProfileState.unavailable;
        _profileError = failure.message;
      },
    );
    _notify();
  }

  /// Returns what went wrong for the UI to show, or null.
  Future<PickProblem?> pickAndUpload(ReceiptSource source) async {
    if (!canPick) return null;
    _isPicking = true;
    _notify();

    List<ReceiptFile> files;
    try {
      files = await _filePicker.pick(source);
    } on MediaPermissionDenied catch (e) {
      return PickProblem._denied(e);
    } catch (_) {
      return const PickProblem(_pickerError);
    } finally {
      _isPicking = false;
      _notify();
    }

    for (final file in files) {
      _items.insert(0, ReceiptUploadItem._('${_nextId++}', file));
    }
    _notify();
    unawaited(_drainQueue());
    return null;
  }

  Future<void> openSettings() => _filePicker.openSettings();

  void retry(ReceiptUploadItem item) {
    if (!item.canRetry || _block != null) return;
    item
      .._phase = UploadPhase.queued
      .._progress = 0
      .._message = null
      .._canRetry = false;
    _notify();
    unawaited(_drainQueue());
  }

  void cancel(ReceiptUploadItem item) {
    if (item.phase == UploadPhase.queued) {
      item
        .._phase = UploadPhase.cancelled
        .._canRetry = true;
      _notify();
    } else {
      item._cancellation?.cancel();
    }
  }

  void remove(ReceiptUploadItem item) {
    if (item.phase == UploadPhase.uploading) return;
    _items.remove(item);
    _notify();
  }

  void clearFinished() {
    _items.removeWhere((item) => !item.isActive && !item._needsStatus);
    _notify();
  }

  Future<void> _drainQueue() async {
    if (_queueRunning) return;
    _queueRunning = true;
    try {
      while (!_disposed) {
        final next = _oldestQueued();
        if (next == null) break;
        await _upload(next);
      }
    } finally {
      _queueRunning = false;
    }
  }

  ReceiptUploadItem? _oldestQueued() {
    for (final item in _items.reversed) {
      if (item.phase == UploadPhase.queued) return item;
    }
    return null;
  }

  Future<void> _upload(ReceiptUploadItem item) async {
    final cancellation = Cancellation();
    item
      .._phase = UploadPhase.uploading
      .._progress = 0
      .._cancellation = cancellation;
    _notify();

    final result = await _uploadReceipt(
      item.file,
      entitlements: _entitlements,
      cancellation: cancellation,
      onProgress: (progress) => _onProgress(item, progress),
    );
    item._cancellation = null;
    if (_disposed) return;

    switch (result) {
      case Success(:final data):
        _onUploaded(item, data);
        _sync?.notifyChanged();
      case Error(:final failure):
        _onUploadFailed(item, failure);
    }
    _notify();
  }

  void _onProgress(ReceiptUploadItem item, double progress) {
    final crossedStep = (progress - item._progress) >= _progressStep;
    if (!crossedStep && progress < 1) return;
    item._progress = progress;
    _notify();
  }

  void _onUploaded(ReceiptUploadItem item, ReceiptUploadResult result) {
    item
      .._progress = 1
      .._receiptId = result.receiptId
      .._message = result.message
      .._processingSince = DateTime.now();

    if (result.isDuplicate) {
      item._phase = UploadPhase.duplicate;
    } else if (result.status.isProcessing) {
      item
        .._phase = UploadPhase.processing
        .._status = result.status;
    } else {
      item
        .._phase = UploadPhase.completed
        .._status = result.status;
    }
    if (item._needsStatus) _startPolling();
  }

  void _onUploadFailed(ReceiptUploadItem item, Failure failure) {
    item
      .._phase = failure is CancelledFailure ? UploadPhase.cancelled : UploadPhase.failed
      .._message = failure is CancelledFailure ? null : failure.message
      .._canRetry = switch (failure) {
        CancelledFailure() ||
        NetworkFailure() ||
        ServiceUnavailableFailure() ||
        ServerFailure() ||
        UnexpectedFailure() =>
          true,
        _ => false,
      };

    if (failure is EntitlementFailure) {
      _block = UploadBlock(
        title: 'Upgrade to upload receipts',
        message: failure.message,
        offersUpgrade: true,
        upgradeUrl: failure.upgradeUrl,
      );
    }
  }

  void _startPolling() {
    _pollTimer ??= Timer.periodic(pollInterval, (_) => _pollStatuses());
  }

  void _stopPolling() {
    _pollTimer?.cancel();
    _pollTimer = null;
  }

  Future<void> _pollStatuses() async {
    if (_isPolling || _disposed) return;

    final now = DateTime.now();
    for (final item in _items.where((i) => i._needsStatus)) {
      final since = item._processingSince ?? now;
      if (now.difference(since) > maxProcessingWait) {
        item
          .._pollStopped = true
          .._message = _stillProcessing;
      }
    }

    final pending = _items.where((i) => i._needsStatus).toList();
    if (pending.isEmpty) {
      _stopPolling();
      _notify();
      return;
    }

    _isPolling = true;
    final result = await _getStatuses(
      pending.map((item) => item.receiptId!).toList(growable: false),
    );
    _isPolling = false;
    if (_disposed) return;

    // Errors (offline, 503 auth_unavailable) keep the session; poll again later.
    if (result case Success(:final data)) {
      final byId = {for (final status in data) status.id: status};
      var settled = false;
      for (final item in pending) {
        final info = byId[item.receiptId];
        if (info == null || !info.found) continue;
        _applyStatus(item, info.status);
        settled |= !item._needsStatus;
      }
      if (settled) _sync?.notifyChanged();
      _notify();
    }
  }

  void _applyStatus(ReceiptUploadItem item, ReceiptProcessingStatus status) {
    item._status = status;
    if (status.isProcessing || item.phase == UploadPhase.duplicate) return;
    if (status.isFailure) {
      item
        .._phase = UploadPhase.failed
        .._message = 'We could not read this receipt. Try a clearer photo.'
        .._canRetry = false;
    } else {
      item
        .._phase = UploadPhase.completed
        .._message = null;
    }
  }

  UploadBlock? _blockFor(ReceiptsProfile profile) {
    if (profile.isSuperadmin) {
      return const UploadBlock(
        title: 'Uploads are disabled',
        message: 'Operational actions are disabled for superadmin accounts. '
            'Use a regular user account to upload receipts.',
      );
    }
    if (!profile.entitlements.aiExtraction) {
      return const UploadBlock(
        title: 'Upgrade to upload receipts',
        message: 'Receipt scanning with AI extraction is not included in your '
            'current plan.',
        offersUpgrade: true,
      );
    }
    return null;
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _stopPolling();
    for (final item in _items) {
      item._cancellation?.cancel();
    }
    super.dispose();
  }
}
