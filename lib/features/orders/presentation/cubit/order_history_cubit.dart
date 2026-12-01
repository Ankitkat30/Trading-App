import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:trading_app_021/features/orders/domain/entities/trade_order.dart';
import 'package:trading_app_021/features/orders/domain/repositories/order_repository.dart';
import 'package:trading_app_021/features/orders/presentation/cubit/order_history_state.dart';

/// Manages executed order history state and live updates.
class OrderHistoryCubit extends Cubit<OrderHistoryState> {
  OrderHistoryCubit(this._repository) : super(OrderHistoryState());

  final OrderRepository _repository;
  StreamSubscription<List<TradeOrder>>? _subscription;

  Future<void> loadOrders() async {
    emit(state.copyWith(status: OrderHistoryStatus.loading));
    final result = await _repository.getOrders();
    result.when(
      success: (orders) {
        emit(
          state.copyWith(
            status: OrderHistoryStatus.loaded,
            orders: orders,
          ),
        );
      },
      failure: (failure) {
        emit(
          state.copyWith(
            status: OrderHistoryStatus.error,
            errorMessage: failure.message,
          ),
        );
      },
    );

    await _subscription?.cancel();
    _subscription = _repository.watchOrders().listen((orders) {
      emit(
        state.copyWith(
          status: OrderHistoryStatus.loaded,
          orders: orders,
        ),
      );
    });
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
