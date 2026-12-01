import 'package:trading_app_021/features/market/domain/entities/stock_price.dart';
import 'package:trading_app_021/features/market/domain/repositories/market_repository.dart';

class GetStockPrice {
  const GetStockPrice(this._repository);
  final MarketRepository _repository;

  StockPrice? call(String symbol) => _repository.getStockPrice(symbol);
}
