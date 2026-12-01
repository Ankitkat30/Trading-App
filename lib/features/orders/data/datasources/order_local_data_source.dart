import '../../../../core/constants/app_constants.dart';
import '../../../../core/services/persistence_service.dart';
import '../models/trade_order_model.dart';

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
}
