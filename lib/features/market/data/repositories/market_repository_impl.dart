import 'package:trading_app_021/core/constants/stock_constants.dart';
import 'package:trading_app_021/features/market/data/datasources/mock_market_data_source.dart';
import 'package:trading_app_021/features/market/domain/entities/stock_price.dart';
import 'package:trading_app_021/features/market/domain/repositories/market_repository.dart';

class MarketRepositoryImpl implements MarketRepository {
  MarketRepositoryImpl(this._dataSource);

  final MockMarketDataSource _dataSource;

  @override
  List<Stock> getStocks() => _dataSource.getStocks();

  @override
  Map<String, StockPrice> getCurrentPrices() => _dataSource.getCurrentPrices();

  @override
  StockPrice? getStockPrice(String symbol) => _dataSource.getStockPrice(symbol);

  @override
  Stream<Map<String, StockPrice>> watchAllPrices() =>
      _dataSource.watchAllPrices();

  @override
  Stream<StockPrice> watchStockPrice(String symbol) =>
      _dataSource.watchStockPrice(symbol);

  @override
  bool get isStressMode => _dataSource.isStressMode;

  @override
  int get ticksPerSecond => _dataSource.ticksPerSecond;

  @override
  void setStressMode(bool enabled) => _dataSource.setStressMode(enabled);
}
