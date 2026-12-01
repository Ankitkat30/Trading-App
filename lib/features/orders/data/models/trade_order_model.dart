import 'package:trading_app_021/features/orders/domain/entities/trade_order.dart';

class TradeOrderModel extends TradeOrder {
  const TradeOrderModel({
    required super.id,
    required super.symbol,
    required super.companyName,
    required super.side,
    required super.quantity,
    required super.executionPricePaise,
    required super.totalValuePaise,
    required super.timestamp,
    required super.walletBalanceAfterPaise,
  });

  factory TradeOrderModel.fromEntity(TradeOrder entity) {
    return TradeOrderModel(
      id: entity.id,
      symbol: entity.symbol,
      companyName: entity.companyName,
      side: entity.side,
      quantity: entity.quantity,
      executionPricePaise: entity.executionPricePaise,
      totalValuePaise: entity.totalValuePaise,
      timestamp: entity.timestamp,
      walletBalanceAfterPaise: entity.walletBalanceAfterPaise,
    );
  }

  factory TradeOrderModel.fromJson(Map<String, dynamic> json) {
    final sideStr = json['side'] as String? ?? 'buy';
    final tsStr = json['timestamp'] as String?;
    return TradeOrderModel(
      id: json['id'] as String? ?? '',
      symbol: (json['symbol'] as String? ?? '').toUpperCase(),
      companyName: json['companyName'] as String? ?? '',
      side: sideStr == 'sell' ? OrderSide.sell : OrderSide.buy,
      quantity: (json['quantity'] as num?)?.toInt() ?? 0,
      executionPricePaise: (json['executionPricePaise'] as num?)?.toInt() ?? 0,
      totalValuePaise: (json['totalValuePaise'] as num?)?.toInt() ?? 0,
      timestamp: tsStr != null
          ? (DateTime.tryParse(tsStr) ?? DateTime.now())
          : DateTime.now(),
      walletBalanceAfterPaise:
          (json['walletBalanceAfterPaise'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'symbol': symbol,
      'companyName': companyName,
      'side': side.name,
      'quantity': quantity,
      'executionPricePaise': executionPricePaise,
      'totalValuePaise': totalValuePaise,
      'timestamp': timestamp.toIso8601String(),
      'walletBalanceAfterPaise': walletBalanceAfterPaise,
    };
  }
}
