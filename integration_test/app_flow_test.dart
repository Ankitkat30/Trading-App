import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:trading_app_021/app/app.dart';
import 'package:trading_app_021/app/di/injection_container.dart';
import 'package:trading_app_021/core/services/market_data_engine.dart';
import 'package:trading_app_021/features/holdings/domain/entities/holding.dart';
import 'package:trading_app_021/features/holdings/domain/repositories/holdings_repository.dart';
import 'package:trading_app_021/features/wallet/domain/repositories/wallet_repository.dart';
import 'package:trading_app_021/features/watchlist/domain/entities/watchlist.dart';
import 'package:trading_app_021/features/watchlist/domain/repositories/watchlist_repository.dart';
import 'package:trading_app_021/shared/models/app_result.dart';

import '../test/helpers/test_persistence_helper.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('End-to-end trading flow with persistence across restart', (
    tester,
  ) async {
    final harness = await TestPersistenceHarness.create();
    addTearDown(harness.dispose);

    var engine = MarketDataEngine();
    await configureDependencies(
      persistenceService: harness.persistence,
      marketDataEngine: engine,
    );
    // Use deterministic prices for predictable assertions without timer jitter.
    engine.emitManualTick(symbol: 'RELIANCE', nextPricePaise: 200000); // ₹2,000

    // 1. Launch application -> Splash -> Phone Login -> OTP -> Security Setup -> Market.
    await tester.pumpWidget(const TradingApp(key: ValueKey('initial_app')));
    await tester.pump(const Duration(milliseconds: 1300));
    await tester.pumpAndSettle();

    // Enter 10-digit Indian phone number.
    await tester.enterText(find.byType(TextFormField), '9876543210');
    await tester.tap(find.text('Get OTP'));
    await tester.pumpAndSettle();

    // Enter demo OTP 123456.
    await tester.enterText(find.byType(TextFormField), '123456');
    await tester.tap(find.text('Verify & Continue'));
    await tester.pumpAndSettle();

    // Set 6-digit PIN 123456 & Biometric enabled.
    await tester.enterText(find.byType(TextFormField), '123456');
    await tester.tap(find.text('Start Trading'));
    await tester.pumpAndSettle();

    // 2. Navigate to Watchlist and create a watchlist.
    await tester.tap(find.text('Watchlist'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Create Watchlist'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'Core');
    await tester.tap(find.text('Create'));
    await tester.pumpAndSettle();

    // 3. Add RELIANCE and TCS.
    await tester.tap(find.text('Add Stocks'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('RELIANCE'));
    await tester.pumpAndSettle();

    // Wait for SnackBar ("Added RELIANCE to Core") to dismiss before tapping bottom button.
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Add Stock to Core'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('TCS'));
    await tester.pumpAndSettle();

    expect(find.text('RELIANCE'), findsOneWidget);
    expect(find.text('TCS'), findsOneWidget);

    // 4. Reorder stocks via repository/cubit action (drag gesture or reorder).
    final wlRepo = sl<WatchlistRepository>();
    final activeWl =
        ((await wlRepo.getWatchlists()) as AppSuccess<List<Watchlist>>)
            .data
            .first;
    await wlRepo.reorderStocks(
      watchlistId: activeWl.id,
      oldIndex: 0,
      newIndex: 2,
    );

    // 5. Navigate to Market.
    await tester.tap(find.text('Market'));
    await tester.pumpAndSettle();

    // 6. Open RELIANCE quote sheet and tap BUY to open Buy Order Ticket.
    await tester.tap(find.text('RELIANCE').first);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('BUY'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('BUY'));
    await tester.pumpAndSettle();

    // 7. Buy 5 shares of RELIANCE @ ₹2,000.00 = ₹10,000.00.
    await tester.enterText(find.byType(TextFormField), '5');
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('BUY RELIANCE'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('BUY RELIANCE'));
    await tester.pumpAndSettle();

    expect(find.text('Buy Order Confirmed'), findsOneWidget);

    // 8. Verify wallet deduction (₹10,00,000 - ₹10,000 = ₹9,90,000 = 99000000 paise).
    final walletBal =
        ((await sl<WalletRepository>().getBalancePaise()) as AppSuccess<int>)
            .data;
    expect(walletBal, 99000000);

    // 9. Verify holding creation.
    final holding = ((await sl<HoldingsRepository>().getHoldingForSymbol(
              'RELIANCE',
            ))
            as AppSuccess<Holding?>)
        .data!;
    expect(holding.quantity, 5);

    // 10. Navigate to Portfolio.
    await tester.ensureVisible(find.text('View Portfolio'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('View Portfolio'));
    await tester.pumpAndSettle();

    // 11. Verify live P&L updates when RELIANCE ticks up to ₹2,200.00.
    engine.emitManualTick(symbol: 'RELIANCE', nextPricePaise: 220000);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('+₹1,000.00'), findsWidgets);

    // 12. Sell 2 shares of RELIANCE @ ₹2,200.00 via Sell bottom sheet.
    await tester.tap(find.text('RELIANCE').first);
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField), '2');
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('SELL RELIANCE'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('SELL RELIANCE'));
    await tester.pumpAndSettle();

    expect(find.text('Sell Order Confirmed'), findsOneWidget);

    // 13. Verify updated holding quantity = 3.
    final updatedHolding = ((await sl<HoldingsRepository>().getHoldingForSymbol(
              'RELIANCE',
            ))
            as AppSuccess<Holding?>)
        .data!;
    expect(updatedHolding.quantity, 3);

    // 14. Restart application (reopen PersistenceService and rewire DI).
    await engine.dispose();
    final reopened = await harness.reopen();
    engine = MarketDataEngine();
    await configureDependencies(
      persistenceService: reopened,
      marketDataEngine: engine,
    );

    await tester.pumpWidget(const TradingApp(key: ValueKey('restarted_app')));
    await tester.pump(const Duration(milliseconds: 1300));
    await tester.pumpAndSettle();

    // Unlock with 6-digit PIN on reopen.
    await tester.enterText(find.byType(TextFormField), '123456');
    await tester.pumpAndSettle();

    // 15. Verify all persisted information is restored.
    final restoredWatchlists =
        ((await sl<WatchlistRepository>().getWatchlists())
                as AppSuccess<List<Watchlist>>)
            .data;
    expect(restoredWatchlists.first.name, 'Core');
    expect(restoredWatchlists.first.symbols, ['TCS', 'RELIANCE']);

    final restoredHolding =
        ((await sl<HoldingsRepository>().getHoldingForSymbol('RELIANCE'))
                as AppSuccess<Holding?>)
            .data!;
    expect(restoredHolding.quantity, 3);

    final restoredBalance =
        ((await sl<WalletRepository>().getBalancePaise()) as AppSuccess<int>)
            .data;
    // 99,000,000 + (2 * 220,000) = 99,440,000 paise
    expect(restoredBalance, 99440000);
  });
}
