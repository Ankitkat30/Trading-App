import 'package:trading_app_021/core/constants/stock_constants.dart';
import 'package:trading_app_021/features/market/domain/repositories/market_repository.dart';

class GetStocks {
  const GetStocks(this._repository);
  final MarketRepository _repository;

  List<Stock> call() => _repository.getStocks();
}
