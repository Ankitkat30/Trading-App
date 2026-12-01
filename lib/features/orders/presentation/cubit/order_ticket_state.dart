import 'package:equatable/equatable.dart';

import 'package:trading_app_021/core/constants/stock_constants.dart';
import 'package:trading_app_021/core/utils/decimal_utils.dart';
import 'package:trading_app_021/features/market/domain/entities/stock_price.dart';
import 'package:trading_app_021/features/orders/domain/entities/trade_order.dart';

enum OrderTicketStatus { initial, ready, submitting, success, failure }

class OrderTicketState extends Equatable {
  const OrderTicketState({
    this.status = OrderTicketStatus.initial,
    required this.stock,
    this.side = OrderSide.buy,
    this.quantityInput = '',
    this.presetVersion = 0,
    this.quantityError,
    this.livePrice,
    this.walletBalancePaise = 0,
    this.heldQuantity = 0,
    this.executedOrder,
    this.errorMessage,
  });

  final OrderTicketStatus status;
  final Stock stock;
  final OrderSide side;
  final String quantityInput;
  final int presetVersion;
  final String? quantityError;
  final StockPrice? livePrice;
  final int walletBalancePaise;
  final int heldQuantity;
  final TradeOrder? executedOrder;
  final String? errorMessage;

  bool get isSubmitting => status == OrderTicketStatus.submitting;

  int get ltpPaise => livePrice?.ltpPaise ?? stock.initialPricePaise;

  int? get parsedQuantity {
    if (quantityError != null) return null;
    final parsed = int.tryParse(quantityInput.trim());
    return (parsed != null && parsed > 0) ? parsed : null;
  }

  int get estimatedOrderValuePaise {
    final qty = parsedQuantity ?? 0;
    return DecimalUtils.calculateOrderValuePaise(
      pricePaise: ltpPaise,
      quantity: qty,
    );
  }

  int get estimatedRemainingBalancePaise {
    final orderVal = estimatedOrderValuePaise;
    return side == OrderSide.buy
        ? walletBalancePaise - orderVal
        : walletBalancePaise + orderVal;
  }

  bool get hasInsufficientBalance =>
      side == OrderSide.buy && estimatedOrderValuePaise > walletBalancePaise;

  bool get hasInsufficientHoldings {
    if (side != OrderSide.sell) return false;
    final qty = parsedQuantity ?? 0;
    return qty > heldQuantity || heldQuantity == 0;
  }

  bool get canSubmit =>
      !isSubmitting &&
      parsedQuantity != null &&
      quantityError == null &&
      !hasInsufficientBalance &&
      !hasInsufficientHoldings;

  OrderTicketState copyWith({
    OrderTicketStatus? status,
    Stock? stock,
    OrderSide? side,
    String? quantityInput,
    int? presetVersion,
    String? quantityError,
    bool clearQuantityError = false,
    StockPrice? livePrice,
    int? walletBalancePaise,
    int? heldQuantity,
    TradeOrder? executedOrder,
    String? errorMessage,
    bool clearErrorMessage = false,
  }) {
    return OrderTicketState(
      status: status ?? this.status,
      stock: stock ?? this.stock,
      side: side ?? this.side,
      quantityInput: quantityInput ?? this.quantityInput,
      presetVersion: presetVersion ?? this.presetVersion,
      quantityError: clearQuantityError
          ? null
          : (quantityError ?? this.quantityError),
      livePrice: livePrice ?? this.livePrice,
      walletBalancePaise: walletBalancePaise ?? this.walletBalancePaise,
      heldQuantity: heldQuantity ?? this.heldQuantity,
      executedOrder: executedOrder ?? this.executedOrder,
      errorMessage: clearErrorMessage
          ? null
          : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [
    status,
    stock,
    side,
    quantityInput,
    presetVersion,
    quantityError,
    livePrice,
    walletBalancePaise,
    heldQuantity,
    executedOrder,
    errorMessage,
  ];
}
