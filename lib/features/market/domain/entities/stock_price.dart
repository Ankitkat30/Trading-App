import 'package:equatable/equatable.dart';

import 'package:trading_app_021/core/utils/decimal_utils.dart';
import 'package:trading_app_021/core/widgets/price_flash_widget.dart';

/// Immutable real-time price snapshot for a single stock.
class StockPrice extends Equatable {
  const StockPrice({
    required this.symbol,
    required this.ltpPaise,
    required this.previousLtpPaise,
    required this.openPricePaise,
    required this.direction,
    required this.timestamp,
    required this.sequence,
  });

  factory StockPrice.initial({
    required String symbol,
    required int initialPricePaise,
    DateTime? timestamp,
  }) {
    return StockPrice(
      symbol: symbol,
      ltpPaise: initialPricePaise,
      previousLtpPaise: initialPricePaise,
      openPricePaise: initialPricePaise,
      direction: PriceDirection.neutral,
      timestamp: timestamp ?? DateTime.now(),
      sequence: 0,
    );
  }

  final String symbol;
  final int ltpPaise;
  final int previousLtpPaise;
  final int openPricePaise;
  final PriceDirection direction;
  final DateTime timestamp;
  final int sequence;

  /// Absolute change from session open price in paise.
  int get dayChangePaise => ltpPaise - openPricePaise;

  /// Percentage change from session open price in basis points (100 bps = 1.00%).
  int get dayChangeBps => DecimalUtils.calculatePercentageBps(
    numeratorPaise: dayChangePaise,
    denominatorPaise: openPricePaise,
  );

  /// Tick-to-tick change in paise.
  int get tickChangePaise => ltpPaise - previousLtpPaise;

  StockPrice copyWithTick({
    required int nextLtpPaise,
    required DateTime timestamp,
  }) {
    final nextDirection = nextLtpPaise > ltpPaise
        ? PriceDirection.up
        : (nextLtpPaise < ltpPaise
              ? PriceDirection.down
              : PriceDirection.neutral);

    return StockPrice(
      symbol: symbol,
      ltpPaise: nextLtpPaise,
      previousLtpPaise: ltpPaise,
      openPricePaise: openPricePaise,
      direction: nextDirection,
      timestamp: timestamp,
      sequence: sequence + 1,
    );
  }

  @override
  List<Object?> get props => [
    symbol,
    ltpPaise,
    previousLtpPaise,
    openPricePaise,
    direction,
    timestamp,
    sequence,
  ];
}
