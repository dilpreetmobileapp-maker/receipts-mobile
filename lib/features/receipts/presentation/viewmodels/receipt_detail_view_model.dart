import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../../core/common/result.dart';
import '../../../../core/errors/failures.dart';
import '../../domain/entities/receipt_record.dart';
import '../../domain/usecases/receipt_usecases.dart';
import '../services/receipts_sync.dart';

/// One receipt: details, original file preview, delete and re-extract.
class ReceiptDetailViewModel extends ChangeNotifier {
  ReceiptDetailViewModel({
    required this.receiptId,
    required GetReceiptDetailUseCase getReceipt,
    required GetReceiptFileUseCase getFile,
    required DeleteReceiptUseCase deleteReceipt,
    required ReExtractReceiptUseCase reExtract,
    required ReceiptsSync sync,
    this.pollInterval = const Duration(milliseconds: 2500),
    this.maxPollDuration = const Duration(minutes: 3),
  })  : _getReceipt = getReceipt,
        _getFile = getFile,
        _deleteReceipt = deleteReceipt,
        _reExtract = reExtract,
        _sync = sync;

  final String receiptId;
  final GetReceiptDetailUseCase _getReceipt;
  final GetReceiptFileUseCase _getFile;
  final DeleteReceiptUseCase _deleteReceipt;
  final ReExtractReceiptUseCase _reExtract;
  final ReceiptsSync _sync;
  final Duration pollInterval;
  final Duration maxPollDuration;

  ReceiptDetail? _receipt;
  bool _isLoading = true;
  String? _error;
  ReceiptFileContent? _file;
  bool _isFileLoading = false;
  String? _fileError;
  bool _isDeleting = false;
  bool _isReExtracting = false;
  bool _disposed = false;
  Timer? _pollTimer;
  DateTime? _pollStartedAt;

  ReceiptDetail? get receipt => _receipt;
  bool get isLoading => _isLoading;
  String? get error => _error;
  ReceiptFileContent? get file => _file;
  bool get isFileLoading => _isFileLoading;
  String? get fileError => _fileError;
  bool get isDeleting => _isDeleting;
  bool get isReExtracting => _isReExtracting;
  bool get isReading => _receipt?.summary.isReading ?? false;
  bool get canAct => _receipt != null && !_isDeleting && !_isReExtracting;

  Future<void> init() async {
    await load();
    if (_receipt != null) unawaited(loadFile());
  }

  Future<void> load({bool quiet = false}) async {
    if (!quiet) {
      _isLoading = true;
      _error = null;
      _notify();
    }
    final result = await _getReceipt(receiptId);
    if (_disposed) return;
    _isLoading = false;
    switch (result) {
      case Success(:final data):
        _receipt = data;
        _error = null;
        _updatePolling();
      case Error(:final failure):
        if (!quiet || _receipt == null) _error = _describe(failure);
    }
    _notify();
  }

  Future<void> loadFile() async {
    _isFileLoading = true;
    _fileError = null;
    _notify();
    final result = await _getFile(receiptId);
    if (_disposed) return;
    _isFileLoading = false;
    switch (result) {
      case Success(:final data):
        _file = data;
      case Error(:final failure):
        _fileError = failure.message;
    }
    _notify();
  }

  /// Returns an error message, or null when deleted.
  Future<String?> delete() async {
    if (!canAct) return null;
    _isDeleting = true;
    _notify();
    final result = await _deleteReceipt(receiptId);
    if (_disposed) return null;
    _isDeleting = false;
    _notify();
    switch (result) {
      case Success():
        _sync.notifyChanged();
        return null;
      case Error(:final failure):
        return failure.message;
    }
  }

  /// Returns an error message, or null when re-extraction started.
  Future<String?> reExtract() async {
    if (!canAct) return null;
    _isReExtracting = true;
    _notify();
    final result = await _reExtract(receiptId);
    if (_disposed) return null;
    _isReExtracting = false;
    switch (result) {
      case Success():
        _sync.notifyChanged();
        _pollStartedAt = DateTime.now();
        await load(quiet: true);
        _startPolling();
        return null;
      case Error(:final failure):
        _notify();
        return failure.message;
    }
  }

  void _updatePolling() {
    if (isReading) {
      _pollStartedAt ??= DateTime.now();
      _startPolling();
    } else {
      _stopPolling();
    }
  }

  void _startPolling() {
    _pollTimer ??= Timer.periodic(pollInterval, (_) => _poll());
  }

  void _stopPolling() {
    _pollTimer?.cancel();
    _pollTimer = null;
    _pollStartedAt = null;
  }

  Future<void> _poll() async {
    final startedAt = _pollStartedAt;
    if (startedAt != null &&
        DateTime.now().difference(startedAt) > maxPollDuration) {
      _stopPolling();
      return;
    }
    final wasReading = isReading;
    await load(quiet: true);
    if (wasReading && !isReading) {
      _sync.notifyChanged();
      unawaited(loadFile());
    }
  }

  String _describe(Failure failure) {
    return switch (failure) {
      PermissionFailure() => 'You do not have access to this receipt.',
      _ => failure.message,
    };
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _stopPolling();
    super.dispose();
  }
}
