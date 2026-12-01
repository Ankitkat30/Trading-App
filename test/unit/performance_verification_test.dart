import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app_021/core/services/market_data_engine.dart';
import 'package:trading_app_021/core/utils/decimal_utils.dart';
import 'package:trading_app_021/features/market/data/datasources/mock_market_data_source.dart';
import 'package:trading_app_021/features/market/data/repositories/market_repository_impl.dart';
import 'package:trading_app_021/features/market/domain/entities/stock_price.dart';
import 'package:trading_app_021/features/market/domain/usecases/get_stocks.dart';
import 'package:trading_app_021/features/market/domain/usecases/watch_market_prices.dart';
import 'package:trading_app_021/features/market/presentation/cubit/market_cubit.dart';
import 'package:trading_app_021/features/market/presentation/cubit/market_state.dart';

void main() {
  group('Money value object', () {
    test('supports exact paise arithmetic and formatting', () {
      const unit = Money(294550); // ₹2,945.50
      final orderTotal = unit.multiplyByQuantity(4);
      expect(orderTotal, const Money(1178200)); // ₹11,782.00
      expect(orderTotal.formatted, '₹11,782.00');

      const wallet = Money(100000000);
      final remaining = wallet - orderTotal;
      expect(remaining + orderTotal, wallet);
      expect(const Money(25000).percentageBpsOf(const Money(100000)), 2500);
    });
  });

  group('Performance & Selective Rebuild Verification', () {
    test('stress mode delivers >= 50 ticks/sec with zero dropped ticks', () async {
      final engine = MarketDataEngine();
      var receivedReliance = 0;
      var receivedSnapshots = 0;

      final sub1 = engine.watchSymbol('RELIANCE').listen((_) {
        receivedReliance++;
      });
      final sub2 = engine.priceStream.listen((_) {
        receivedSnapshots++;
      });

      engine.setStressMode(true);
      engine.start();

      await Future<void>.delayed(const Duration(milliseconds: 950));
      engine.stop();

      expect(engine.totalTicksEmitted, greaterThanOrEqualTo(50));
      expect(receivedSnapshots, engine.totalSnapshotsEmitted);
      expect(receivedReliance, greaterThanOrEqualTo(5));

      await sub1.cancel();
      await sub2.cancel();
      await engine.dispose();
    });

    testWidgets(
      'updating RELIANCE 10 times rebuilds ONLY RELIANCE and 0 times for TCS and INFY',
      (tester) async {
        final engine = MarketDataEngine();
        final repo = MarketRepositoryImpl(MockMarketDataSource(engine));
        final cubit = MarketCubit(
          marketRepository: repo,
          getStocks: GetStocks(repo),
          watchMarketPrices: WatchMarketPrices(repo),
        )..initialize();

        final buildCounts = <String, int>{
          'RELIANCE': 0,
          'TCS': 0,
          'INFY': 0,
        };

        Widget trackedRow(String symbol) {
          return BlocSelector<MarketCubit, MarketState, StockPrice?>(
            selector: (state) => state.prices[symbol],
            builder: (context, price) {
              buildCounts[symbol] = (buildCounts[symbol] ?? 0) + 1;
              return Text('$symbol: ${price?.ltpPaise ?? 0}');
            },
          );
        }

        await tester.pumpWidget(
          BlocProvider<MarketCubit>.value(
            value: cubit,
            child: MaterialApp(
              home: Scaffold(
                body: Column(
                  children: [
                    trackedRow('RELIANCE'),
                    trackedRow('TCS'),
                    trackedRow('INFY'),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pump();

        // Initial build count = 1 for each row.
        expect(buildCounts['RELIANCE'], 1);
        expect(buildCounts['TCS'], 1);
        expect(buildCounts['INFY'], 1);

        // Emit 10 consecutive ticks ONLY for RELIANCE.
        for (var i = 1; i <= 10; i++) {
          engine.emitManualTick(
            symbol: 'RELIANCE',
            nextPricePaise: 294550 + (i * 100),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 10));
        }

        // RELIANCE rebuilt 1 + 10 = 11 times; TCS and INFY stayed at 1 (0 extra rebuilds).
        expect(buildCounts['RELIANCE'], 11);
        expect(buildCounts['TCS'], 1);
        expect(buildCounts['INFY'], 1);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.runAsync(() async {
          await cubit.close();
          await engine.dispose();
        });
      },
    );
  });
}
