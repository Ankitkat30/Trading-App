/// Supported Indian equity exchanges.
enum Exchange {
  nse('NSE'),
  bse('BSE');

  const Exchange(this.label);
  final String label;
}

/// Market simulation and UI timing constants.
abstract final class MarketConstants {
  /// Default tick interval in normal mode (500ms per batch of stocks).
  static const Duration normalTickInterval = Duration(milliseconds: 600);

  /// Stress-test tick interval: emits ticks for all 10 stocks every 150ms
  /// (~66.7 ticks/sec overall, >= 5 ticks/sec per stock).
  static const Duration stressTickInterval = Duration(milliseconds: 150);

  /// Minimum allowed stock price in paise (₹1.00) to ensure prices stay positive.
  static const int minStockPricePaise = 100;

  /// Maximum single-tick percentage move in basis points (e.g. 120 bps = 1.20%).
  static const int maxTickMoveBps = 120;

  /// Duration of the green/red price update flash animation.
  static const Duration priceFlashDuration = Duration(milliseconds: 450);

  /// Number of stocks updated per tick in normal mode.
  static const int normalBatchSize = 4;
}
