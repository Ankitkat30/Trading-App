import 'package:equatable/equatable.dart';

enum OrderSide { buy, sell }

/// Immutable executed order record.
class TradeOrder extends Equatable {
  const TradeOrder({
    required this.id,
    required this.symbol,
    required this.companyName,
    required this.side,
    required this.quantity,
    required this.executionPricePaise,
    required this.totalValuePaise,
    required this.timestamp,
    required this.walletBalanceAfterPaise,
  });

  final String id;
  final String symbol;
  final String companyName;
  final OrderSide side;
  final int quantity;
  final int executionPricePaise;
  final int totalValuePaise;
  final DateTime timestamp;
  final int walletBalanceAfterPaise;

  @override
  List<Object?> get props => [
    id,
    symbol,
    companyName,
    side,
    quantity,
    executionPricePaise,
    totalValuePaise,
    timestamp,
    walletBalanceAfterPaise,
  ];
}
