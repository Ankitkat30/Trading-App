import '../../../../core/constants/stock_constants.dart';
import '../repositories/market_repository.dart';

class GetStocks {
  const GetStocks(this._repository);
  final MarketRepository _repository;

  List<Stock> call() => _repository.getStocks();
}
