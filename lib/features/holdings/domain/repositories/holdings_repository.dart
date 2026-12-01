import 'package:trading_app_021/features/holdings/domain/entities/holding.dart';
import 'package:trading_app_021/shared/models/app_result.dart';

abstract interface class HoldingsRepository {
  Future<AppResult<List<Holding>>> getHoldings();
  Stream<List<Holding>> watchHoldings();
  Future<AppResult<Holding?>> getHoldingForSymbol(String symbol);
  Future<AppResult<List<Holding>>> applyBuy({
    required String symbol,
    required String companyName,
    required int quantity,
    required int executionPricePaise,
  });
  Future<AppResult<List<Holding>>> applySell({
    required String symbol,
    required int quantity,
  });
  Future<AppResult<void>> restoreHoldings(List<Holding> holdings);
}
