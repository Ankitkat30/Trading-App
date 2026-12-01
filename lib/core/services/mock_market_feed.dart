import 'dart:math';

import 'package:trading_app_021/core/constants/market_constants.dart';
import 'package:trading_app_021/core/constants/stock_constants.dart';
import 'package:trading_app_021/core/utils/decimal_utils.dart';

/// Raw price tick emitted by [MockMarketFeed].
class MarketTick {
  const MarketTick({
    required this.symbol,
    required this.pricePaise,
    required this.timestamp,
  });

  final String symbol;
  final int pricePaise;
  final DateTime timestamp;
}

/// Generates independent random-walk price movements for the 10 master stocks.
class MockMarketFeed {
  MockMarketFeed({Random? random}) : _random = random ?? Random();

  final Random _random;
  int _roundRobinCursor = 0;

  /// Generates a batch of independent ticks given the current price map.
  ///
  /// When [allStocks] is true (stress mode), emits a tick for every stock.
  /// Otherwise, emits [MarketConstants.normalBatchSize] stocks in round-robin.
  List<MarketTick> generateTicks({
    required Map<String, int> currentPricesPaise,
    required bool allStocks,
  }) {
    const stocks = StockConstants.masterStocks;
    final now = DateTime.now();
    final count = allStocks ? stocks.length : MarketConstants.normalBatchSize;
    final ticks = <MarketTick>[];

    for (var i = 0; i < count; i++) {
      final index = allStocks ? i : (_roundRobinCursor + i) % stocks.length;
      final stock = stocks[index];
      final current = currentPricesPaise[stock.symbol] ?? stock.initialPricePaise;

      // Random delta between -maxTickMoveBps and +maxTickMoveBps, avoiding 0 most of the time.
      var deltaBps =
          _random.nextInt(MarketConstants.maxTickMoveBps * 2 + 1) -
          MarketConstants.maxTickMoveBps;
      if (deltaBps == 0) {
        deltaBps = _random.nextBool() ? 5 : -5;
      }

      final nextPrice = DecimalUtils.applyBpsDelta(
        basePricePaise: current,
        deltaBps: deltaBps,
        minPricePaise: MarketConstants.minStockPricePaise,
      );

      ticks.add(
        MarketTick(
          symbol: stock.symbol,
          pricePaise: nextPrice,
          timestamp: now,
        ),
      );
    }

    if (!allStocks) {
      _roundRobinCursor = (_roundRobinCursor + count) % stocks.length;
    }

    return ticks;
  }
}
