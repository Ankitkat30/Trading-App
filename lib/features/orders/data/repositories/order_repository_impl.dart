import 'dart:async';

import 'package:trading_app_021/core/error/app_exception.dart';
import 'package:trading_app_021/core/error/error_handler.dart';
import 'package:trading_app_021/features/orders/data/datasources/order_local_data_source.dart';
import 'package:trading_app_021/features/orders/data/models/trade_order_model.dart';
import 'package:trading_app_021/features/orders/domain/entities/trade_order.dart';
import 'package:trading_app_021/features/orders/domain/repositories/order_repository.dart';
import 'package:trading_app_021/features/orders/presentation/cubit/notification_state.dart';
import 'package:trading_app_021/shared/models/app_result.dart';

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

  @override
  List<TradeNotification> getNotifications() =>
      _localDataSource.loadNotifications();

  @override
  Future<void> saveNotifications(List<TradeNotification> notifications) =>
      _localDataSource.saveNotifications(notifications);

  Future<void> dispose() async {
    await _ordersController.close();
  }
}
