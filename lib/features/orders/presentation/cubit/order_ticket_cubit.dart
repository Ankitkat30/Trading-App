import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trading_app_021/core/constants/stock_constants.dart';
import 'package:trading_app_021/core/utils/validators.dart';
import 'package:trading_app_021/features/holdings/domain/repositories/holdings_repository.dart';
import 'package:trading_app_021/features/market/domain/entities/stock_price.dart';
import 'package:trading_app_021/features/market/domain/repositories/market_repository.dart';
import 'package:trading_app_021/features/orders/domain/entities/trade_order.dart';
import 'package:trading_app_021/features/orders/domain/usecases/execute_order.dart';
import 'package:trading_app_021/features/orders/presentation/cubit/order_ticket_state.dart';
import 'package:trading_app_021/features/wallet/domain/repositories/wallet_repository.dart';

/// Manages Buy/Sell order ticket state, live LTP subscription, validation, and atomic submission.
class OrderTicketCubit extends Cubit<OrderTicketState> {
  OrderTicketCubit({
    required Stock stock,
    required MarketRepository marketRepository,
    required WalletRepository walletRepository,
    required HoldingsRepository holdingsRepository,
    required ExecuteOrderUseCase executeOrder,
  }) : _marketRepository = marketRepository,
       _walletRepository = walletRepository,
       _holdingsRepository = holdingsRepository,
       _executeOrder = executeOrder,
       super(OrderTicketState(stock: stock));

  final MarketRepository _marketRepository;
  final WalletRepository _walletRepository;
  final HoldingsRepository _holdingsRepository;
  final ExecuteOrderUseCase _executeOrder;

  StreamSubscription<StockPrice>? _priceSubscription;

  Future<void> initialize() async {
    final symbol = state.stock.symbol;
    final livePrice = _marketRepository.getStockPrice(symbol);

    final balanceResult = await _walletRepository.getBalancePaise();
    final holdingResult = await _holdingsRepository.getHoldingForSymbol(symbol);

    var balance = 0;
    balanceResult.when(success: (b) => balance = b, failure: (_) {});

    var heldQty = 0;
    holdingResult.when(
      success: (h) => heldQty = h?.quantity ?? 0,
      failure: (_) {},
    );

    emit(
      state.copyWith(
        status: OrderTicketStatus.ready,
        livePrice: livePrice,
        walletBalancePaise: balance,
        heldQuantity: heldQty,
      ),
    );

    await _priceSubscription?.cancel();
    _priceSubscription = _marketRepository
        .watchStockPrice(symbol)
        .listen((price) {
          emit(state.copyWith(livePrice: price));
        });
  }

  void setSide(OrderSide side) {
    emit(
      state.copyWith(
        side: side,
        status: OrderTicketStatus.ready,
        clearErrorMessage: true,
      ),
    );
  }

  void updateQuantity(String raw) {
    final error = Validators.validateOrderQuantity(raw);
    emit(
      state.copyWith(
        quantityInput: raw,
        quantityError: error,
        clearQuantityError: error == null,
        status: OrderTicketStatus.ready,
        clearErrorMessage: true,
      ),
    );
  }

  void selectQuantityPreset(String preset) {
    final error = Validators.validateOrderQuantity(preset);
    emit(
      state.copyWith(
        quantityInput: preset,
        presetVersion: state.presetVersion + 1,
        quantityError: error,
        clearQuantityError: error == null,
        status: OrderTicketStatus.ready,
        clearErrorMessage: true,
      ),
    );
  }

  Future<void> submitOrder() async {
    if (state.isSubmitting) return;

    final validationError = Validators.validateOrderQuantity(
      state.quantityInput,
    );
    if (validationError != null) {
      emit(
        state.copyWith(
          quantityError: validationError,
          status: OrderTicketStatus.failure,
          errorMessage: validationError,
        ),
      );
      return;
    }

    final qty = int.parse(state.quantityInput.trim());

    emit(
      state.copyWith(
        status: OrderTicketStatus.submitting,
        clearErrorMessage: true,
      ),
    );

    final result = await _executeOrder(
      symbol: state.stock.symbol,
      side: state.side,
      quantity: qty,
    );

    result.when(
      success: (order) {
        emit(
          state.copyWith(
            status: OrderTicketStatus.success,
            executedOrder: order,
            walletBalancePaise: order.walletBalanceAfterPaise,
          ),
        );
      },
      failure: (failure) {
        emit(
          state.copyWith(
            status: OrderTicketStatus.failure,
            errorMessage: failure.message,
          ),
        );
      },
    );
  }

  @override
  Future<void> close() async {
    await _priceSubscription?.cancel();
    return super.close();
  }
}
