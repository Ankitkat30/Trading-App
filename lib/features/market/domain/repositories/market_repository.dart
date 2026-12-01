import 'package:trading_app_021/core/constants/stock_constants.dart';
import 'package:trading_app_021/features/market/domain/entities/stock_price.dart';

/// Contract for accessing stock master data and real-time price streams.
abstract interface class MarketRepository {
  List<Stock> getStocks();
  Map<String, StockPrice> getCurrentPrices();
  StockPrice? getStockPrice(String symbol);
  Stream<Map<String, StockPrice>> watchAllPrices();
  Stream<StockPrice> watchStockPrice(String symbol);
  bool get isStressMode;
  int get ticksPerSecond;
  void setStressMode(bool enabled);
}
