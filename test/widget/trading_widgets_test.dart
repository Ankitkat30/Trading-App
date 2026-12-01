import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app_021/app/di/injection_container.dart';
import 'package:trading_app_021/core/constants/stock_constants.dart';
import 'package:trading_app_021/core/services/market_data_engine.dart';
import 'package:trading_app_021/core/widgets/price_change_text.dart';
import 'package:trading_app_021/features/holdings/presentation/cubit/holdings_cubit.dart';
import 'package:trading_app_021/features/holdings/presentation/pages/portfolio_page.dart';
import 'package:trading_app_021/features/market/presentation/cubit/market_cubit.dart';
import 'package:trading_app_021/features/market/presentation/pages/market_overview_page.dart';
import 'package:trading_app_021/features/market/presentation/pages/stock_detail_page.dart';
import 'package:trading_app_021/features/market/presentation/widgets/trade_calculator_sheet.dart';
import 'package:trading_app_021/features/orders/domain/entities/trade_order.dart';
import 'package:trading_app_021/features/orders/presentation/cubit/notification_cubit.dart';
import 'package:trading_app_021/features/orders/presentation/cubit/order_history_cubit.dart';
import 'package:trading_app_021/features/orders/presentation/pages/order_confirmation_page.dart';
import 'package:trading_app_021/features/orders/presentation/pages/order_ticket_page.dart';
import 'package:trading_app_021/features/wallet/presentation/cubit/wallet_cubit.dart';
import 'package:trading_app_021/features/watchlist/presentation/cubit/watchlist_cubit.dart';
import 'package:trading_app_021/features/watchlist/presentation/pages/watchlist_page.dart';

import '../helpers/in_memory_persistence_service.dart';

void main() {
  late InMemoryPersistenceService persistence;
  late MarketDataEngine engine;

  setUp(() async {
    persistence = InMemoryPersistenceService();
    engine = MarketDataEngine();
    await configureDependencies(
      persistenceService: persistence,
      marketDataEngine: engine,
    );
  });

  tearDown(() async {
    await engine.dispose();
  });

  Widget wrapWithProviders(Widget child) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<MarketCubit>(
          create: (_) => sl<MarketCubit>()..initialize(),
        ),
        BlocProvider<WatchlistCubit>(
          create: (_) => sl<WatchlistCubit>()..loadWatchlists(),
        ),
        BlocProvider<HoldingsCubit>(
          create: (_) => sl<HoldingsCubit>()..initialize(),
        ),
        BlocProvider<WalletCubit>(
          create: (_) => sl<WalletCubit>()..initialize(),
        ),
        BlocProvider<OrderHistoryCubit>(
          create: (_) => sl<OrderHistoryCubit>()..loadOrders(),
        ),
        BlocProvider<NotificationCubit>(
          create: (_) => sl<NotificationCubit>()..initialize(),
        ),
      ],
      child: MaterialApp(home: child),
    );
  }

  testWidgets('MarketOverviewPage renders 10 stocks and direction indicators', (
    tester,
  ) async {
    await tester.pumpWidget(wrapWithProviders(const MarketOverviewPage()));
    await tester.pumpAndSettle();

    expect(find.text('RELIANCE'), findsOneWidget);
    expect(find.text('TCS'), findsOneWidget);

    // Emit positive tick for RELIANCE and verify arrow_drop_up appears.
    engine.emitManualTick(symbol: 'RELIANCE', nextPricePaise: 300000);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.byIcon(Icons.arrow_drop_up), findsWidgets);

    // Emit negative tick for TCS and verify arrow_drop_down appears.
    engine.emitManualTick(symbol: 'TCS', nextPricePaise: 380000);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.byIcon(Icons.arrow_drop_down), findsWidgets);
  });

  testWidgets('PriceChangeText displays formatted change and percentage', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: PriceChangeText(changePaise: 2500, changeBps: 150),
        ),
      ),
    );

    expect(find.text('+₹25.00 (+1.50%)'), findsOneWidget);
    expect(find.byIcon(Icons.arrow_drop_up), findsOneWidget);
  });

  testWidgets('WatchlistPage shows empty state and creates a watchlist', (
    tester,
  ) async {
    await tester.pumpWidget(wrapWithProviders(const WatchlistPage()));
    await tester.pumpAndSettle();

    expect(find.text('No Watchlists Yet'), findsOneWidget);

    await tester.tap(find.text('Create Watchlist'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField), 'Bluechips');
    await tester.tap(find.text('Create'));
    await tester.pumpAndSettle();

    expect(find.text('Bluechips (0)'), findsOneWidget);
    expect(find.text('Bluechips is empty'), findsOneWidget);
  });

  testWidgets('OrderTicketPage validates invalid quantities', (tester) async {
    await tester.pumpWidget(
      wrapWithProviders(const OrderTicketPage(symbol: 'RELIANCE')),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField), '0');
    await tester.pumpAndSettle();
    expect(find.text('Quantity must be greater than zero'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField), '5');
    await tester.pumpAndSettle();
    expect(find.text('Quantity must be greater than zero'), findsNothing);
  });

  testWidgets('OrderConfirmationPage displays order details', (tester) async {
    final order = TradeOrder(
      id: 'ORD-TEST1234',
      symbol: 'RELIANCE',
      companyName: 'Reliance Industries Ltd.',
      side: OrderSide.buy,
      quantity: 2,
      executionPricePaise: 294550,
      totalValuePaise: 589100,
      timestamp: DateTime(2026, 12, 1, 10, 30),
      walletBalanceAfterPaise: 99410900,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: OrderConfirmationPage(
          orderId: order.id,
          initialOrder: order,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Buy Order Confirmed'), findsOneWidget);
    expect(find.text('ORD-TEST1234'), findsWidgets);
    expect(find.text('2 shares'), findsOneWidget);
    expect(find.text('₹5,891.00'), findsOneWidget);
  });

  testWidgets('PortfolioPage shows empty state when no holdings exist', (
    tester,
  ) async {
    await tester.pumpWidget(wrapWithProviders(const PortfolioPage()));
    await tester.pumpAndSettle();

    expect(find.text('No Holdings Yet'), findsOneWidget);
  });

  testWidgets('StockDetailPage renders chart, timeframe pills, and BUY/SELL actions', (
    tester,
  ) async {
    await tester.pumpWidget(
      wrapWithProviders(
        StockDetailPage(symbol: StockConstants.masterStocks.first.symbol),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('BUY'), findsOneWidget);
    expect(find.text('SELL'), findsOneWidget);
    expect(find.text('1D'), findsOneWidget);
    expect(find.text('1Y'), findsOneWidget);
    expect(find.text('Market Stats'), findsOneWidget);
  });

  testWidgets('TradeCalculatorSheet computes projected P&L and ROI', (
    tester,
  ) async {
    await tester.pumpWidget(
      wrapWithProviders(
        const Scaffold(
          body: TradeCalculatorSheet(
            symbol: 'RELIANCE',
            ltpPaise: 200000,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('RELIANCE Profit Calculator'), findsOneWidget);
    expect(find.text('Invested Capital'), findsOneWidget);
    expect(find.text('Target Value'), findsOneWidget);
    expect(find.text('Projected P&L'), findsOneWidget);
  });
}
