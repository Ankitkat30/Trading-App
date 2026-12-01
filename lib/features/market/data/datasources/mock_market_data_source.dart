import 'package:trading_app_021/core/constants/stock_constants.dart';
import 'package:trading_app_021/core/services/market_data_engine.dart';
import 'package:trading_app_021/features/market/domain/entities/stock_price.dart';

/// Data source backed by the centralized [MarketDataEngine].
class MockMarketDataSource {
  MockMarketDataSource(this._engine);

  final MarketDataEngine _engine;

  List<Stock> getStocks() => StockConstants.masterStocks;

  Map<String, StockPrice> getCurrentPrices() => _engine.currentPrices;

  StockPrice? getStockPrice(String symbol) => _engine.getPrice(symbol);

  Stream<Map<String, StockPrice>> watchAllPrices() => _engine.priceStream;

  Stream<StockPrice> watchStockPrice(String symbol) =>
      _engine.watchSymbol(symbol);

  bool get isStressMode => _engine.isStressMode;

  int get ticksPerSecond => _engine.ticksPerSecond;

  void setStressMode(bool enabled) => _engine.setStressMode(enabled);
}
