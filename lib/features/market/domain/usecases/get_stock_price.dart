import '../entities/stock_price.dart';
import '../repositories/market_repository.dart';

class GetStockPrice {
  const GetStockPrice(this._repository);
  final MarketRepository _repository;

  StockPrice? call(String symbol) => _repository.getStockPrice(symbol);
}
