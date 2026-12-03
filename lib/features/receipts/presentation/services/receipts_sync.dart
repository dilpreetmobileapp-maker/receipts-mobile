import 'dart:async';

/// App-wide signal that receipt data changed (upload, delete, re-extract),
/// so lists can refresh without screens knowing about each other.
class ReceiptsSync {
  final StreamController<void> _changes = StreamController<void>.broadcast();

  Stream<void> get changes => _changes.stream;

  void notifyChanged() {
    if (!_changes.isClosed) _changes.add(null);
  }

  Future<void> dispose() => _changes.close();
}
