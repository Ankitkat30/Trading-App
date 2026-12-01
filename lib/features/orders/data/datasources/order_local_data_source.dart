import 'package:trading_app_021/core/constants/app_constants.dart';
import 'package:trading_app_021/core/services/persistence_service.dart';
import 'package:trading_app_021/features/orders/data/models/trade_order_model.dart';
import 'package:trading_app_021/features/orders/presentation/cubit/notification_state.dart';

class OrderLocalDataSource {
  OrderLocalDataSource(this._persistence);

  final PersistenceService _persistence;

  List<TradeOrderModel> loadOrders() {
    final raw = _persistence.readJsonList(
      AppConstants.ordersBox,
      AppConstants.ordersKey,
    );
    if (raw == null) return const [];
    final results = <TradeOrderModel>[];
    for (final item in raw) {
      final model = TradeOrderModel.fromJson(item);
      if (model.id.isNotEmpty && model.symbol.isNotEmpty && model.quantity > 0) {
        results.add(model);
      }
    }
    return results;
  }

  Future<void> saveOrders(List<TradeOrderModel> orders) async {
    await _persistence.writeJsonList(
      AppConstants.ordersBox,
      AppConstants.ordersKey,
      orders.map((o) => o.toJson()).toList(growable: false),
    );
  }

  List<TradeNotification> loadNotifications() {
    final raw = _persistence.readJsonList(
      AppConstants.ordersBox,
      AppConstants.notificationsKey,
    );
    if (raw == null) return const [];
    final results = <TradeNotification>[];
    for (final item in raw) {
      final orderMap = item['order'];
      if (orderMap is! Map<String, dynamic>) continue;
      final order = TradeOrderModel.fromJson(orderMap);
      final id = item['id'] as String? ?? '';
      final createdStr = item['createdAt'] as String?;
      if (id.isNotEmpty && order.id.isNotEmpty) {
        results.add(
          TradeNotification(
            id: id,
            order: order,
            createdAt: createdStr != null
                ? (DateTime.tryParse(createdStr) ?? order.timestamp)
                : order.timestamp,
            isRead: item['isRead'] as bool? ?? false,
          ),
        );
      }
    }
    return results;
  }

  Future<void> saveNotifications(List<TradeNotification> notifications) async {
    await _persistence.writeJsonList(
      AppConstants.ordersBox,
      AppConstants.notificationsKey,
      notifications
          .map(
            (n) => {
              'id': n.id,
              'createdAt': n.createdAt.toIso8601String(),
              'isRead': n.isRead,
              'order': TradeOrderModel.fromEntity(n.order).toJson(),
            },
          )
          .toList(growable: false),
    );
  }
}
