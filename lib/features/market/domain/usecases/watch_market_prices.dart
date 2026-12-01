import '../entities/stock_price.dart';
import '../repositories/market_repository.dart';

class WatchMarketPrices {
  const WatchMarketPrices(this._repository);
  final MarketRepository _repository;

  Stream<Map<String, StockPrice>> call() => _repository.watchAllPrices();
}
