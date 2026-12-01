import 'package:equatable/equatable.dart';

import 'package:trading_app_021/features/orders/domain/entities/trade_order.dart';

enum OrderHistoryStatus { initial, loading, loaded, error }

class OrderHistoryState extends Equatable {
  OrderHistoryState({
    this.status = OrderHistoryStatus.initial,
    List<TradeOrder> orders = const [],
    this.errorMessage,
  }) : orders = List.unmodifiable(orders);

  final OrderHistoryStatus status;
  final List<TradeOrder> orders;
  final String? errorMessage;

  OrderHistoryState copyWith({
    OrderHistoryStatus? status,
    List<TradeOrder>? orders,
    String? errorMessage,
  }) {
    return OrderHistoryState(
      status: status ?? this.status,
      orders: orders ?? this.orders,
      errorMessage: errorMessage,
    );
  }

  @override
  List<Object?> get props => [status, orders, errorMessage];
}
