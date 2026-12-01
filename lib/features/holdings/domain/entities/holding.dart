import 'package:equatable/equatable.dart';

import 'package:trading_app_021/core/utils/decimal_utils.dart';

/// Immutable portfolio holding for a single stock.
class Holding extends Equatable {
  const Holding({
    required this.symbol,
    required this.companyName,
    required this.quantity,
    required this.averagePricePaise,
  });

  final String symbol;
  final String companyName;
  final int quantity;
  final int averagePricePaise;

  /// Total invested capital in paise (`quantity * averagePricePaise`).
  int get investedValuePaise => DecimalUtils.calculateOrderValuePaise(
    pricePaise: averagePricePaise,
    quantity: quantity,
  );

  /// Current market value in paise at [ltpPaise].
  int currentValuePaise(int ltpPaise) => DecimalUtils.calculateOrderValuePaise(
    pricePaise: ltpPaise,
    quantity: quantity,
  );

  /// Unrealized P&L in paise at [ltpPaise].
  int unrealizedPnlPaise(int ltpPaise) => DecimalUtils.calculatePnlPaise(
    currentValuePaise: currentValuePaise(ltpPaise),
    investedValuePaise: investedValuePaise,
  );

  /// Unrealized P&L percentage in basis points (100 bps = 1.00%) at [ltpPaise].
  int pnlBps(int ltpPaise) => DecimalUtils.calculatePercentageBps(
    numeratorPaise: unrealizedPnlPaise(ltpPaise),
    denominatorPaise: investedValuePaise,
  );

  Holding copyWith({
    String? symbol,
    String? companyName,
    int? quantity,
    int? averagePricePaise,
  }) {
    return Holding(
      symbol: symbol ?? this.symbol,
      companyName: companyName ?? this.companyName,
      quantity: quantity ?? this.quantity,
      averagePricePaise: averagePricePaise ?? this.averagePricePaise,
    );
  }

  @override
  List<Object?> get props => [symbol, companyName, quantity, averagePricePaise];
}
