import 'package:trading_app_021/core/constants/stock_constants.dart';
import 'package:trading_app_021/core/error/app_failure.dart';
import 'package:trading_app_021/core/utils/decimal_utils.dart';
import 'package:trading_app_021/features/holdings/domain/entities/holding.dart';
import 'package:trading_app_021/features/holdings/domain/repositories/holdings_repository.dart';
import 'package:trading_app_021/features/market/domain/repositories/market_repository.dart';
import 'package:trading_app_021/features/orders/domain/entities/trade_order.dart';
import 'package:trading_app_021/features/orders/domain/repositories/order_repository.dart';
import 'package:trading_app_021/features/wallet/domain/repositories/wallet_repository.dart';
import 'package:trading_app_021/shared/models/app_result.dart';
import 'package:uuid/uuid.dart';

/// Executes a Buy or Sell order atomically across Wallet, Holdings, and Orders.
///
/// Validates inputs, fetches the latest LTP directly from [MarketRepository]
/// (backed by [MarketDataEngine]), performs exact integer-paise arithmetic,
/// and rolls back state if any persistence step fails.
class ExecuteOrderUseCase {
  ExecuteOrderUseCase({
    required MarketRepository marketRepository,
    required WalletRepository walletRepository,
    required HoldingsRepository holdingsRepository,
    required OrderRepository orderRepository,
    Uuid? uuid,
  }) : _marketRepository = marketRepository,
       _walletRepository = walletRepository,
       _holdingsRepository = holdingsRepository,
       _orderRepository = orderRepository,
       _uuid = uuid ?? const Uuid();

  final MarketRepository _marketRepository;
  final WalletRepository _walletRepository;
  final HoldingsRepository _holdingsRepository;
  final OrderRepository _orderRepository;
  final Uuid _uuid;

  bool _isExecuting = false;

  Future<AppResult<TradeOrder>> call({
    required String symbol,
    required OrderSide side,
    required int quantity,
  }) async {
    if (_isExecuting) {
      return const AppResultFailure(
        OrderExecutionFailure('An order is already being processed.'),
      );
    }

    _isExecuting = true;
    try {
      return await _executeInternal(
        symbol: symbol,
        side: side,
        quantity: quantity,
      );
    } finally {
      _isExecuting = false;
    }
  }

  Future<AppResult<TradeOrder>> _executeInternal({
    required String symbol,
    required OrderSide side,
    required int quantity,
  }) async {
    final upper = symbol.toUpperCase();
    final stock = StockConstants.findBySymbol(upper);
    if (stock == null) {
      return AppResultFailure(
        ValidationFailure('Unknown stock symbol: $upper'),
      );
    }

    if (quantity <= 0) {
      return const AppResultFailure(
        ValidationFailure('Quantity must be a positive whole number.'),
      );
    }

    // Always read the latest LTP from the centralized MarketDataEngine.
    final livePrice = _marketRepository.getStockPrice(upper);
    if (livePrice == null || livePrice.ltpPaise <= 0) {
      return AppResultFailure(
        MarketDataFailure('Live market price unavailable for $upper.'),
      );
    }

    final executionPricePaise = livePrice.ltpPaise;
    final totalValuePaise = DecimalUtils.calculateOrderValuePaise(
      pricePaise: executionPricePaise,
      quantity: quantity,
    );

    // Snapshot current state for atomic rollback if needed.
    final balanceResult = await _walletRepository.getBalancePaise();
    if (balanceResult is AppResultFailure<int>) {
      return AppResultFailure(balanceResult.failure);
    }
    final previousBalance = (balanceResult as AppSuccess<int>).data;

    final holdingsResult = await _holdingsRepository.getHoldings();
    if (holdingsResult is AppResultFailure<List<Holding>>) {
      return AppResultFailure(holdingsResult.failure);
    }
    final previousHoldings = (holdingsResult as AppSuccess<List<Holding>>).data;

    final int updatedBalance;

    if (side == OrderSide.buy) {
      if (previousBalance < totalValuePaise) {
        return const AppResultFailure(
          InsufficientBalanceFailure(
            'Insufficient wallet balance to place this buy order.',
          ),
        );
      }

      final deductResult = await _walletRepository.deductFunds(totalValuePaise);
      if (deductResult is AppResultFailure<int>) {
        return AppResultFailure(deductResult.failure);
      }
      updatedBalance = (deductResult as AppSuccess<int>).data;

      final buyHoldingResult = await _holdingsRepository.applyBuy(
        symbol: upper,
        companyName: stock.companyName,
        quantity: quantity,
        executionPricePaise: executionPricePaise,
      );
      if (buyHoldingResult is AppResultFailure<List<Holding>>) {
        await _walletRepository.restoreBalance(previousBalance);
        return AppResultFailure(buyHoldingResult.failure);
      }
    } else {
      final existingHolding = previousHoldings
          .where((h) => h.symbol == upper)
          .firstOrNull;
      if (existingHolding == null) {
        return AppResultFailure(
          InsufficientHoldingsFailure('You do not hold any shares of $upper.'),
        );
      }
      if (quantity > existingHolding.quantity) {
        return AppResultFailure(
          InsufficientHoldingsFailure(
            'Cannot sell $quantity shares. Available: ${existingHolding.quantity}.',
          ),
        );
      }

      final sellHoldingResult = await _holdingsRepository.applySell(
        symbol: upper,
        quantity: quantity,
      );
      if (sellHoldingResult is AppResultFailure<List<Holding>>) {
        return AppResultFailure(sellHoldingResult.failure);
      }

      final creditResult = await _walletRepository.creditFunds(totalValuePaise);
      if (creditResult is AppResultFailure<int>) {
        await _holdingsRepository.restoreHoldings(previousHoldings);
        return AppResultFailure(creditResult.failure);
      }
      updatedBalance = (creditResult as AppSuccess<int>).data;
    }

    final order = TradeOrder(
      id: 'ORD-${_uuid.v4().substring(0, 8).toUpperCase()}',
      symbol: upper,
      companyName: stock.companyName,
      side: side,
      quantity: quantity,
      executionPricePaise: executionPricePaise,
      totalValuePaise: totalValuePaise,
      timestamp: DateTime.now(),
      walletBalanceAfterPaise: updatedBalance,
    );

    final recordResult = await _orderRepository.recordOrder(order);
    if (recordResult is AppResultFailure<TradeOrder>) {
      // Roll back both wallet and holdings on order persistence failure.
      await _walletRepository.restoreBalance(previousBalance);
      await _holdingsRepository.restoreHoldings(previousHoldings);
      return AppResultFailure(recordResult.failure);
    }

    return AppSuccess(order);
  }
}
