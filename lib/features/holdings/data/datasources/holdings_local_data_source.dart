import 'package:trading_app_021/core/constants/app_constants.dart';
import 'package:trading_app_021/core/constants/stock_constants.dart';
import 'package:trading_app_021/core/services/persistence_service.dart';
import 'package:trading_app_021/features/holdings/data/models/holding_model.dart';

class HoldingsLocalDataSource {
  HoldingsLocalDataSource(this._persistence);

  final PersistenceService _persistence;

  List<HoldingModel> loadHoldings() {
    final raw = _persistence.readJsonList(
      AppConstants.holdingsBox,
      AppConstants.holdingsKey,
    );
    if (raw == null) return const [];
    final results = <HoldingModel>[];
    for (final item in raw) {
      final model = HoldingModel.fromJson(item);
      if (model.symbol.isNotEmpty &&
          StockConstants.findBySymbol(model.symbol) != null &&
          model.quantity > 0 &&
          model.averagePricePaise > 0) {
        results.add(model);
      }
    }
    return results;
  }

  Future<void> saveHoldings(List<HoldingModel> holdings) async {
    await _persistence.writeJsonList(
      AppConstants.holdingsBox,
      AppConstants.holdingsKey,
      holdings.map((h) => h.toJson()).toList(growable: false),
    );
  }
}
