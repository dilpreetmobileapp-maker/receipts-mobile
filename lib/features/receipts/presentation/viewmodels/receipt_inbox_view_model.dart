import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../../core/common/result.dart';
import '../../domain/entities/accounting_connection.dart';
import '../../domain/entities/receipt_inbox.dart';
import '../../domain/entities/receipt_record.dart';
import '../../domain/usecases/accounting_usecases.dart';
import '../../domain/usecases/receipt_usecases.dart';
import '../services/receipts_sync.dart';

/// Receipts list under the upload area: tabs, search, paging, live refresh.
class ReceiptInboxViewModel extends ChangeNotifier {
  ReceiptInboxViewModel({
    required ListReceiptsUseCase listReceipts,
    required GetReceiptStatsUseCase getStats,
    required CheckAccountingConnectionUseCase checkConnection,
    required GetAccountingStatusUseCase getAccountingStatus,
    required ReceiptsSync sync,
    this.autoRefreshInterval = const Duration(seconds: 5),
    this.searchDebounce = const Duration(milliseconds: 400),
    this.connectionCheckInterval = const Duration(minutes: 5),
  })  : _listReceipts = listReceipts,
        _getStats = getStats,
        _checkConnection = checkConnection,
        _getAccountingStatus = getAccountingStatus {
    _syncSubscription = sync.changes.listen((_) => refresh(quiet: true));
  }

  final ListReceiptsUseCase _listReceipts;
  final GetReceiptStatsUseCase _getStats;
  final CheckAccountingConnectionUseCase _checkConnection;
  final GetAccountingStatusUseCase _getAccountingStatus;
  final Duration autoRefreshInterval;
  final Duration searchDebounce;

  /// Website re-checks the connection every 5 minutes (and on tab focus).
  final Duration connectionCheckInterval;
  late final StreamSubscription<void> _syncSubscription;

  ReceiptInboxTab _tab = ReceiptInboxTab.toReview;
  List<ReceiptSummary> _items = const [];
  int _total = 0;
  int _page = 0;
  int _totalPages = 1;
  String _search = '';
  bool _isLoading = false;
  bool _isLoadingMore = false;
  String? _error;
  String? _loadMoreError;
  ReceiptStats? _stats;
  AccountingConnection? _connection;
  int _generation = 0;
  bool _disposed = false;
  Timer? _autoRefreshTimer;
  Timer? _debounceTimer;
  Timer? _connectionTimer;
  bool _onboardingRequested = false;
  bool _onboardingHandled = false;

  ReceiptInboxTab get tab => _tab;
  List<ReceiptSummary> get items => _items;
  int get total => _total;
  String get search => _search;
  bool get isLoading => _isLoading;
  bool get isLoadingMore => _isLoadingMore;
  bool get hasMore => _page < _totalPages;
  String? get error => _error;
  String? get loadMoreError => _loadMoreError;
  ReceiptStats? get stats => _stats;
  AccountingConnection? get connection => _connection;
  bool get isEmpty => !_isLoading && _error == null && _items.isEmpty;

  Future<void> init() async {
    _connectionTimer ??=
        Timer.periodic(connectionCheckInterval, (_) => loadConnection());
    await Future.wait([_loadFirstPage(), loadConnection()]);
  }

  /// Health check first, then provider details for a connected workspace.
  /// Transient results keep the last known state, like the website.
  Future<void> loadConnection() async {
    final health = switch (await _checkConnection()) {
      Success(:final data) when !data.transient => data,
      _ => null,
    };
    if (_disposed) return;

    if (health == null) {
      if (_connection == null) await _applyDetailedStatus();
      return;
    }
    if (health.requestsOnboarding && !_onboardingHandled) {
      _onboardingRequested = true;
    }
    _connection = health;
    _notify();
    if (health.connected) await _applyDetailedStatus();
  }

  /// One-shot: the screen should open the provider cards again.
  bool takeOnboardingRequest() {
    if (!_onboardingRequested) return false;
    _onboardingRequested = false;
    _onboardingHandled = true;
    return true;
  }

  Future<void> _applyDetailedStatus() async {
    final result = await _getAccountingStatus();
    if (_disposed) return;
    if (result case Success(:final data)) {
      final current = _connection;
      _connection = current == null ? data : current.withDetails(data);
      _notify();
    }
  }

  Future<void> selectTab(ReceiptInboxTab tab) async {
    if (tab == _tab) return;
    _tab = tab;
    await _loadFirstPage();
  }

  void updateSearch(String value) {
    if (value.trim() == _search.trim()) {
      _search = value;
      return;
    }
    _search = value;
    _debounceTimer?.cancel();
    _debounceTimer = Timer(searchDebounce, _loadFirstPage);
  }

  /// Pull-to-refresh and background refresh. Reloads the first page.
  Future<void> refresh({bool quiet = false}) => _loadFirstPage(quiet: quiet);

  Future<void> loadMore() async {
    if (!hasMore || _isLoadingMore || _isLoading) return;
    _isLoadingMore = true;
    _loadMoreError = null;
    _notify();

    final generation = _generation;
    final result = await _listReceipts(_query(page: _page + 1));
    if (_disposed || generation != _generation) return;
    _isLoadingMore = false;

    switch (result) {
      case Success(:final data):
        final known = {for (final item in _items) item.id};
        _items = [
          ..._items,
          ...data.items.where((item) => !known.contains(item.id)),
        ];
        _page = data.page;
        _totalPages = data.totalPages;
        _total = data.total;
      case Error(:final failure):
        _loadMoreError = failure.message;
    }
    _scheduleAutoRefresh();
    _notify();
  }

  Future<void> _loadFirstPage({bool quiet = false}) async {
    final generation = ++_generation;
    if (!quiet) {
      _isLoading = true;
      _error = null;
      _loadMoreError = null;
      if (_items.isNotEmpty) _items = const [];
      _notify();
    }

    final (list, stats) =
        await (_listReceipts(_query(page: 1)), _getStats()).wait;
    if (_disposed || generation != _generation) return;
    _isLoading = false;

    if (stats case Success(:final data)) _stats = data;
    switch (list) {
      case Success(:final data):
        _items = data.items;
        _page = data.page;
        _totalPages = data.totalPages;
        _total = data.total;
        _error = null;
      case Error(:final failure):
        // Keep showing the last good list during a quiet refresh.
        if (!quiet || _items.isEmpty) _error = failure.message;
    }
    _scheduleAutoRefresh();
    _notify();
  }

  ReceiptListQuery _query({required int page}) =>
      ReceiptListQuery(tab: _tab, page: page, search: _search);

  /// Polls while documents are being read, like the website (every 5s).
  /// Only when the first page is shown, so scrolled pages are not reset.
  void _scheduleAutoRefresh() {
    final shouldRefresh = _page <= 1 &&
        (_tab == ReceiptInboxTab.processing ||
            _items.any((item) => item.isReading));
    if (!shouldRefresh) {
      _autoRefreshTimer?.cancel();
      _autoRefreshTimer = null;
      return;
    }
    _autoRefreshTimer ??= Timer.periodic(
      autoRefreshInterval,
      (_) => refresh(quiet: true),
    );
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _autoRefreshTimer?.cancel();
    _debounceTimer?.cancel();
    _connectionTimer?.cancel();
    _syncSubscription.cancel();
    super.dispose();
  }
}
