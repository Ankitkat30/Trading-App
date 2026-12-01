import '../../../../shared/models/app_result.dart';
import '../entities/trade_order.dart';

abstract interface class OrderRepository {
  Future<AppResult<List<TradeOrder>>> getOrders();
  Stream<List<TradeOrder>> watchOrders();
  Future<AppResult<TradeOrder?>> getOrderById(String orderId);
  Future<AppResult<TradeOrder>> recordOrder(TradeOrder order);
}
