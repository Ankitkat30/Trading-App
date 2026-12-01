import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:trading_app_021/core/constants/app_constants.dart';
import 'package:trading_app_021/core/error/app_failure.dart';
import 'package:trading_app_021/core/services/market_data_engine.dart';
import 'package:trading_app_021/features/holdings/data/datasources/holdings_local_data_source.dart';
import 'package:trading_app_021/features/holdings/data/repositories/holdings_repository_impl.dart';
import 'package:trading_app_021/features/holdings/domain/entities/holding.dart';
import 'package:trading_app_021/features/holdings/presentation/cubit/holdings_cubit.dart';
import 'package:trading_app_021/features/holdings/presentation/cubit/holdings_state.dart';
import 'package:trading_app_021/features/market/data/datasources/mock_market_data_source.dart';
import 'package:trading_app_021/features/market/data/repositories/market_repository_impl.dart';
import 'package:trading_app_021/features/orders/data/datasources/order_local_data_source.dart';
import 'package:trading_app_021/features/orders/data/repositories/order_repository_impl.dart';
import 'package:trading_app_021/features/orders/domain/entities/trade_order.dart';
import 'package:trading_app_021/features/orders/domain/repositories/order_repository.dart';
import 'package:trading_app_021/features/orders/domain/usecases/execute_order.dart';
import 'package:trading_app_021/features/wallet/data/datasources/wallet_local_data_source.dart';
import 'package:trading_app_021/features/wallet/data/repositories/wallet_repository_impl.dart';
import 'package:trading_app_021/shared/models/app_result.dart';

import '../helpers/test_persistence_helper.dart';

class _MockOrderRepository extends Mock implements OrderRepository {}

class _FakeTradeOrder extends Fake implements TradeOrder {}

void main() {
  late TestPersistenceHarness harness;
  late MarketDataEngine engine;
  late MarketRepositoryImpl marketRepo;
  late WalletRepositoryImpl walletRepo;
  late HoldingsRepositoryImpl holdingsRepo;
  late OrderRepositoryImpl orderRepo;
  late ExecuteOrderUseCase executeOrder;

  setUpAll(() {
    registerFallbackValue(_FakeTradeOrder());
  });

  setUp(() async {
    harness = await TestPersistenceHarness.create();
    engine = MarketDataEngine();
    marketRepo = MarketRepositoryImpl(MockMarketDataSource(engine));
    walletRepo = WalletRepositoryImpl(
      WalletLocalDataSource(harness.persistence),
    );
    holdingsRepo = HoldingsRepositoryImpl(
      HoldingsLocalDataSource(harness.persistence),
    );
    orderRepo = OrderRepositoryImpl(
      OrderLocalDataSource(harness.persistence),
    );
    executeOrder = ExecuteOrderUseCase(
      marketRepository: marketRepo,
      walletRepository: walletRepo,
      holdingsRepository: holdingsRepo,
      orderRepository: orderRepo,
    );
  });

  tearDown(() async {
    await engine.dispose();
    await walletRepo.dispose();
    await holdingsRepo.dispose();
    await orderRepo.dispose();
    await harness.dispose();
  });

  test('executes buy, updates weighted average cost, then partial and full sell', () async {
    // Set deterministic LTP for RELIANCE: ₹2,000.00 (200000 paise)
    engine.emitManualTick(symbol: 'RELIANCE', nextPricePaise: 200000);

    // Buy 10 shares @ ₹2,000.00 = ₹20,000.00 (2000000 paise)
    final buy1 = await executeOrder(
      symbol: 'RELIANCE',
      side: OrderSide.buy,
      quantity: 10,
    );
    expect(buy1.isSuccess, isTrue);
    final balanceAfter1 =
        ((await walletRepo.getBalancePaise()) as AppSuccess<int>).data;
    expect(balanceAfter1, AppConstants.initialWalletBalancePaise - 2000000);

    // Price moves to ₹2,300.00 (230000 paise), buy 10 more
    engine.emitManualTick(symbol: 'RELIANCE', nextPricePaise: 230000);
    final buy2 = await executeOrder(
      symbol: 'RELIANCE',
      side: OrderSide.buy,
      quantity: 10,
    );
    expect(buy2.isSuccess, isTrue);

    final holding = ((await holdingsRepo.getHoldingForSymbol('RELIANCE'))
            as AppSuccess<Holding?>)
        .data!;
    expect(holding.quantity, 20);
    // Weighted average: (10*200000 + 10*230000)/20 = 215000 (₹2,150.00)
    expect(holding.averagePricePaise, 215000);

    // Partial sell: sell 5 shares @ ₹2,300.00
    final sell1 = await executeOrder(
      symbol: 'RELIANCE',
      side: OrderSide.sell,
      quantity: 5,
    );
    expect(sell1.isSuccess, isTrue);

    final holdingAfterPartial =
        ((await holdingsRepo.getHoldingForSymbol('RELIANCE'))
                as AppSuccess<Holding?>)
            .data!;
    expect(holdingAfterPartial.quantity, 15);
    expect(holdingAfterPartial.averagePricePaise, 215000);

    // Full sell: sell remaining 15 shares
    final sell2 = await executeOrder(
      symbol: 'RELIANCE',
      side: OrderSide.sell,
      quantity: 15,
    );
    expect(sell2.isSuccess, isTrue);

    final holdingAfterFull =
        ((await holdingsRepo.getHoldingForSymbol('RELIANCE'))
                as AppSuccess<Holding?>)
            .data;
    expect(holdingAfterFull, isNull);
  });

  test('rejects insufficient balance and insufficient holdings without mutating state', () async {
    engine.emitManualTick(symbol: 'TCS', nextPricePaise: 400000); // ₹4,000.00

    // Attempt to buy 300 shares = ₹12,00,000 > ₹10,00,000 initial wallet
    final overBuy = await executeOrder(
      symbol: 'TCS',
      side: OrderSide.buy,
      quantity: 300,
    );
    expect(overBuy.isFailure, isTrue);
    expect(
      (overBuy as AppResultFailure<TradeOrder>).failure,
      isA<InsufficientBalanceFailure>(),
    );

    final balance =
        ((await walletRepo.getBalancePaise()) as AppSuccess<int>).data;
    expect(balance, AppConstants.initialWalletBalancePaise);

    // Attempt to sell unheld stock
    final overSell = await executeOrder(
      symbol: 'TCS',
      side: OrderSide.sell,
      quantity: 1,
    );
    expect(overSell.isFailure, isTrue);
    expect(
      (overSell as AppResultFailure<TradeOrder>).failure,
      isA<InsufficientHoldingsFailure>(),
    );
  });

  test('rolls back wallet and holdings if order persistence fails', () async {
    final failingOrderRepo = _MockOrderRepository();
    when(() => failingOrderRepo.recordOrder(any())).thenAnswer(
      (_) async => const AppResultFailure(StorageFailure('Disk write failed')),
    );

    final atomicUseCase = ExecuteOrderUseCase(
      marketRepository: marketRepo,
      walletRepository: walletRepo,
      holdingsRepository: holdingsRepo,
      orderRepository: failingOrderRepo,
    );

    engine.emitManualTick(symbol: 'INFY', nextPricePaise: 150000);
    final res = await atomicUseCase(
      symbol: 'INFY',
      side: OrderSide.buy,
      quantity: 10,
    );

    expect(res.isFailure, isTrue);
    final balance =
        ((await walletRepo.getBalancePaise()) as AppSuccess<int>).data;
    final holdings =
        ((await holdingsRepo.getHoldings()) as AppSuccess<List<Holding>>).data;
    expect(balance, AppConstants.initialWalletBalancePaise);
    expect(holdings, isEmpty);
  });

  test('HoldingsCubit computes aggregate P&L and sorts deterministically', () async {
    engine.emitManualTick(symbol: 'RELIANCE', nextPricePaise: 200000);
    engine.emitManualTick(symbol: 'TCS', nextPricePaise: 300000);

    await executeOrder(symbol: 'RELIANCE', side: OrderSide.buy, quantity: 10);
    await executeOrder(symbol: 'TCS', side: OrderSide.buy, quantity: 10);

    // Move RELIANCE up (+10,000p/share = +100,000p) and TCS down (-5,000p/share = -50,000p)
    engine.emitManualTick(symbol: 'RELIANCE', nextPricePaise: 210000);
    engine.emitManualTick(symbol: 'TCS', nextPricePaise: 295000);

    final cubit = HoldingsCubit(
      holdingsRepository: holdingsRepo,
      marketRepository: marketRepo,
    );
    await cubit.initialize();

    expect(cubit.state.holdings.map((h) => h.symbol).toList(), [
      'RELIANCE',
      'TCS',
    ]);
    expect(cubit.state.summary.totalInvestedPaise, 5000000);
    expect(cubit.state.summary.totalCurrentValuePaise, 5050000);
    expect(cubit.state.summary.totalPnlPaise, 50000);

    cubit.setSortOption(HoldingSortOption.marketValueDescending);
    expect(cubit.state.holdings.map((h) => h.symbol).toList(), [
      'TCS',
      'RELIANCE',
    ]);

    cubit.setSortOption(HoldingSortOption.symbol);
    expect(cubit.state.holdings.map((h) => h.symbol).toList(), [
      'RELIANCE',
      'TCS',
    ]);

    await cubit.close();
  });
}
