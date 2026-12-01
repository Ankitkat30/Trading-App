import 'dart:async';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app_021/core/constants/market_constants.dart';
import 'package:trading_app_021/core/constants/stock_constants.dart';
import 'package:trading_app_021/core/services/market_data_engine.dart';
import 'package:trading_app_021/core/services/mock_market_feed.dart';
import 'package:trading_app_021/core/widgets/price_flash_widget.dart';
import 'package:trading_app_021/features/market/domain/entities/stock_price.dart';

void main() {
  group('MarketDataEngine', () {
    late MarketDataEngine engine;

    setUp(() {
      engine = MarketDataEngine(feed: MockMarketFeed(random: Random(42)));
    });

    tearDown(() async {
      await engine.dispose();
    });

    test('initializes all 10 master stocks with positive starting prices', () {
      final prices = engine.currentPrices;
      expect(prices.length, 10);
      for (final stock in StockConstants.masterStocks) {
        final price = prices[stock.symbol];
        expect(price, isNotNull);
        expect(price!.ltpPaise, stock.initialPricePaise);
        expect(price.ltpPaise, greaterThan(0));
        expect(price.direction, PriceDirection.neutral);
      }
    });

    test('computes day change, percentage bps, and direction accurately', () {
      final initial = engine.getPrice('RELIANCE')!;
      final nextPaise = initial.openPricePaise + 2945;

      engine.emitManualTick(
        symbol: 'RELIANCE',
        nextPricePaise: nextPaise,
      );

      final updated = engine.getPrice('RELIANCE')!;
      expect(updated.ltpPaise, nextPaise);
      expect(updated.previousLtpPaise, initial.ltpPaise);
      expect(updated.dayChangePaise, 2945);
      expect(updated.direction, PriceDirection.up);
      expect(updated.dayChangeBps, greaterThan(0));
    });

    test('clamps prices to remain strictly positive', () {
      engine.emitManualTick(symbol: 'ITC', nextPricePaise: -500);
      final updated = engine.getPrice('ITC')!;
      expect(updated.ltpPaise, MarketConstants.minStockPricePaise);
      expect(updated.ltpPaise, greaterThan(0));
    });

    test('all consumers receive identical prices from single engine', () async {
      final streamSnapshots = <Map<String, StockPrice>>[];
      final symbolTicks = <StockPrice>[];

      final sub1 = engine.priceStream.listen(streamSnapshots.add);
      final sub2 = engine.watchSymbol('TCS').listen(symbolTicks.add);

      engine.emitManualTick(symbol: 'TCS', nextPricePaise: 395000);
      await Future<void>.delayed(Duration.zero);

      expect(symbolTicks.length, 1);
      expect(streamSnapshots.length, 1);
      expect(symbolTicks.first.ltpPaise, 395000);
      expect(streamSnapshots.first['TCS']?.ltpPaise, 395000);
      expect(engine.getPrice('TCS')?.ltpPaise, 395000);

      await sub1.cancel();
      await sub2.cancel();
    });

    test('stress mode emits at least 50 ticks per second overall', () async {
      var totalTicks = 0;
      final completer = Completer<void>();

      final sub = engine.watchSymbol('RELIANCE').listen((_) {
        // Count per-stock ticks; 10 stocks per batch.
      });
      final allSub = engine.priceStream.listen((_) {
        totalTicks += StockConstants.masterStocks.length;
        if (totalTicks >= 50 && !completer.isCompleted) {
          completer.complete();
        }
      });

      engine.setStressMode(true);
      engine.start();

      await completer.future.timeout(const Duration(seconds: 1));
      expect(totalTicks, greaterThanOrEqualTo(50));

      engine.stop();
      await sub.cancel();
      await allSub.cancel();
    });
  });
}
