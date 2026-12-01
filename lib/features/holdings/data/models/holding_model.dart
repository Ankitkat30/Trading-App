import 'package:trading_app_021/core/constants/stock_constants.dart';
import 'package:trading_app_021/features/holdings/domain/entities/holding.dart';

class HoldingModel extends Holding {
  const HoldingModel({
    required super.symbol,
    required super.companyName,
    required super.quantity,
    required super.averagePricePaise,
  });

  factory HoldingModel.fromEntity(Holding entity) {
    return HoldingModel(
      symbol: entity.symbol,
      companyName: entity.companyName,
      quantity: entity.quantity,
      averagePricePaise: entity.averagePricePaise,
    );
  }

  factory HoldingModel.fromJson(Map<String, dynamic> json) {
    final symbol = (json['symbol'] as String? ?? '').toUpperCase();
    final stock = StockConstants.findBySymbol(symbol);
    final companyName =
        json['companyName'] as String? ?? stock?.companyName ?? symbol;
    final quantity = (json['quantity'] as num?)?.toInt() ?? 0;
    final avgPrice = (json['averagePricePaise'] as num?)?.toInt() ?? 0;
    return HoldingModel(
      symbol: symbol,
      companyName: companyName,
      quantity: quantity,
      averagePricePaise: avgPrice,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'symbol': symbol,
      'companyName': companyName,
      'quantity': quantity,
      'averagePricePaise': averagePricePaise,
    };
  }
}
