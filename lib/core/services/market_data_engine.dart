import 'dart:async';
import 'dart:collection';

import 'package:trading_app_021/core/constants/market_constants.dart';
import 'package:trading_app_021/core/constants/stock_constants.dart';
import 'package:trading_app_021/core/services/mock_market_feed.dart';
import 'package:trading_app_021/features/market/domain/entities/stock_price.dart';

/// Centralized real-time market data engine.
///
/// Acts as the single source of truth for all stock prices across Market,
/// Watchlist, Order Ticket, and Portfolio features. Never restarted on tab switches.
class MarketDataEngine {
  MarketDataEngine({MockMarketFeed? feed})
    : _feed = feed ?? MockMarketFeed() {
    _initializePrices();
  }

  final MockMarketFeed _feed;
  final Map<String, StockPrice> _prices = {};

  final StreamController<Map<String, StockPrice>> _snapshotController =
      StreamController<Map<String, StockPrice>>.broadcast();

  final StreamController<StockPrice> _tickController =
      StreamController<StockPrice>.broadcast();

  Timer? _timer;
  bool _isRunning = false;
  bool _isStressMode = false;
  bool _isDisposed = false;
  Duration _tickInterval = MarketConstants.normalTickInterval;

  // Rolling 1-second tick counter and cumulative telemetry for diagnostics.
  final List<DateTime> _recentTickTimestamps = [];
  int _totalTicksEmitted = 0;
  int _totalSnapshotsEmitted = 0;

  void _initializePrices() {
    final now = DateTime.now();
    for (final stock in StockConstants.masterStocks) {
      _prices[stock.symbol] = StockPrice.initial(
        symbol: stock.symbol,
        initialPricePaise: stock.initialPricePaise,
        timestamp: now,
      );
    }
  }

  bool get isRunning => _isRunning;
  bool get isStressMode => _isStressMode;
  Duration get tickInterval => _tickInterval;
  int get totalTicksEmitted => _totalTicksEmitted;
  int get totalSnapshotsEmitted => _totalSnapshotsEmitted;

  /// Unmodifiable snapshot of all current stock prices.
  Map<String, StockPrice> get currentPrices => UnmodifiableMapView(_prices);

  /// Synchronous lookup of the latest price for [symbol].
  StockPrice? getPrice(String symbol) => _prices[symbol.toUpperCase()];

  /// Broadcast stream of full price map snapshots.
  Stream<Map<String, StockPrice>> get priceStream => _snapshotController.stream;

  /// Broadcast stream of individual [StockPrice] updates for a specific [symbol].
  Stream<StockPrice> watchSymbol(String symbol) {
    final upper = symbol.toUpperCase();
    return _tickController.stream.where((price) => price.symbol == upper);
  }

  /// Number of individual stock ticks emitted in the last second.
  int get ticksPerSecond {
    final cutoff = DateTime.now().subtract(const Duration(seconds: 1));
    _recentTickTimestamps.removeWhere((t) => t.isBefore(cutoff));
    return _recentTickTimestamps.length;
  }

  /// Starts the market feed timer if not already running.
  void start() {
    if (_isDisposed || _isRunning) return;
    _isRunning = true;
    _scheduleTimer();
  }

  /// Stops the market feed timer without clearing current prices.
  void stop() {
    _timer?.cancel();
    _timer = null;
    _isRunning = false;
  }

  /// Enables or disables stress mode (50+ ticks/sec overall, >=5 ticks/sec/stock).
  void setStressMode(bool enabled) {
    if (_isDisposed || _isStressMode == enabled) return;
    _isStressMode = enabled;
    _tickInterval = enabled
        ? MarketConstants.stressTickInterval
        : MarketConstants.normalTickInterval;
    if (_isRunning) {
      _scheduleTimer();
    }
  }

  /// Overrides tick interval for debugging or testing.
  void setTickInterval(Duration interval) {
    if (_isDisposed) return;
    _tickInterval = interval;
    if (_isRunning) {
      _scheduleTimer();
    }
  }

  /// Manually processes a tick (useful for deterministic unit tests).
  void emitManualTick({
    required String symbol,
    required int nextPricePaise,
    DateTime? timestamp,
  }) {
    if (_isDisposed) return;
    final upper = symbol.toUpperCase();
    final existing = _prices[upper];
    if (existing == null) return;

    final ts = timestamp ?? DateTime.now();
    final updated = existing.copyWithTick(
      nextLtpPaise: nextPricePaise < MarketConstants.minStockPricePaise
          ? MarketConstants.minStockPricePaise
          : nextPricePaise,
      timestamp: ts,
    );
    _prices[upper] = updated;
    _recentTickTimestamps.add(ts);
    _totalTicksEmitted++;
    _totalSnapshotsEmitted++;

    if (!_tickController.isClosed) {
      _tickController.add(updated);
    }
    if (!_snapshotController.isClosed) {
      _snapshotController.add(UnmodifiableMapView(_prices));
    }
  }

  void _scheduleTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(_tickInterval, (_) => _onTick());
  }

  void _onTick() {
    if (_isDisposed) return;
    final currentPaise = {
      for (final entry in _prices.entries) entry.key: entry.value.ltpPaise,
    };

    final ticks = _feed.generateTicks(
      currentPricesPaise: currentPaise,
      allStocks: _isStressMode,
    );

    for (final tick in ticks) {
      final existing = _prices[tick.symbol];
      if (existing == null) continue;
      final updated = existing.copyWithTick(
        nextLtpPaise: tick.pricePaise,
        timestamp: tick.timestamp,
      );
      _prices[tick.symbol] = updated;
      _recentTickTimestamps.add(tick.timestamp);
      _totalTicksEmitted++;
      if (!_tickController.isClosed) {
        _tickController.add(updated);
      }
    }

    if (!_snapshotController.isClosed) {
      _totalSnapshotsEmitted++;
      _snapshotController.add(UnmodifiableMapView(_prices));
    }
  }

  Future<void> dispose() async {
    if (_isDisposed) return;
    _isDisposed = true;
    stop();
    await _tickController.close();
    await _snapshotController.close();
  }
}
