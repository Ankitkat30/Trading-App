import 'dart:async';

import '../../../../core/error/app_exception.dart';
import '../../../../core/error/error_handler.dart';
import '../../../../shared/models/app_result.dart';
import '../../domain/entities/trade_order.dart';
import '../../domain/repositories/order_repository.dart';
import '../datasources/order_local_data_source.dart';
import '../models/trade_order_model.dart';

class OrderRepositoryImpl implements OrderRepository {
  OrderRepositoryImpl(this._localDataSource);

  final OrderLocalDataSource _localDataSource;
  final StreamController<List<TradeOrder>> _ordersController =
      StreamController<List<TradeOrder>>.broadcast();

  @override
  Future<AppResult<List<TradeOrder>>> getOrders() async {
    try {
      final orders = _localDataSource.loadOrders();
      return AppSuccess(List.unmodifiable(orders));
    } catch (e) {
      return AppResultFailure(ErrorHandler.toFailure(e));
    }
  }

  @override
  Stream<List<TradeOrder>> watchOrders() => _ordersController.stream;

  @override
  Future<AppResult<TradeOrder?>> getOrderById(String orderId) async {
    try {
      final orders = _localDataSource.loadOrders();
      final match = orders.where((o) => o.id == orderId).firstOrNull;
      return AppSuccess(match);
    } catch (e) {
      return AppResultFailure(ErrorHandler.toFailure(e));
    }
  }

  @override
  Future<AppResult<TradeOrder>> recordOrder(TradeOrder order) async {
    try {
      final existing = _localDataSource.loadOrders();
      if (existing.any((o) => o.id == order.id)) {
        throw DuplicateItemException('Order ${order.id} already exists.');
      }
      final model = TradeOrderModel.fromEntity(order);
      // Prepend newest order first.
      final updated = [model, ...existing];
      await _localDataSource.saveOrders(updated);
      _ordersController.add(List.unmodifiable(updated));
      return AppSuccess(model);
    } catch (e) {
      return AppResultFailure(ErrorHandler.toFailure(e));
    }
  }

  Future<void> dispose() async {
    await _ordersController.close();
  }
}
