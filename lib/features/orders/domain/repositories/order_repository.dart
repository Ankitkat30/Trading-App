import 'package:trading_app_021/features/orders/domain/entities/trade_order.dart';
import 'package:trading_app_021/features/orders/presentation/cubit/notification_state.dart';
import 'package:trading_app_021/shared/models/app_result.dart';

abstract interface class OrderRepository {
  Future<AppResult<List<TradeOrder>>> getOrders();
  Stream<List<TradeOrder>> watchOrders();
  Future<AppResult<TradeOrder?>> getOrderById(String orderId);
  Future<AppResult<TradeOrder>> recordOrder(TradeOrder order);
  List<TradeNotification> getNotifications();
  Future<void> saveNotifications(List<TradeNotification> notifications);
}
