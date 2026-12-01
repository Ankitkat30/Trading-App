import 'package:trading_app_021/features/market/domain/entities/stock_price.dart';
import 'package:trading_app_021/features/market/domain/repositories/market_repository.dart';

class WatchMarketPrices {
  const WatchMarketPrices(this._repository);
  final MarketRepository _repository;

  Stream<Map<String, StockPrice>> call() => _repository.watchAllPrices();
}
