import 'package:equatable/equatable.dart';

import 'package:trading_app_021/core/utils/decimal_utils.dart';
import 'package:trading_app_021/features/holdings/domain/entities/holding.dart';

enum HoldingsStatus { initial, loading, loaded, error }

enum HoldingSortOption {
  pnlDescending('P&L (High to Low)'),
  symbol('Symbol (A-Z)'),
  marketValueDescending('Market Value');

  const HoldingSortOption(this.label);
  final String label;
}

class PortfolioSummary extends Equatable {
  const PortfolioSummary({
    required this.totalInvestedPaise,
    required this.totalCurrentValuePaise,
    required this.totalPnlPaise,
    required this.totalPnlBps,
  });

  static const PortfolioSummary empty = PortfolioSummary(
    totalInvestedPaise: 0,
    totalCurrentValuePaise: 0,
    totalPnlPaise: 0,
    totalPnlBps: 0,
  );

  final int totalInvestedPaise;
  final int totalCurrentValuePaise;
  final int totalPnlPaise;
  final int totalPnlBps;

  @override
  List<Object?> get props => [
    totalInvestedPaise,
    totalCurrentValuePaise,
    totalPnlPaise,
    totalPnlBps,
  ];
}

class HoldingsState extends Equatable {
  HoldingsState({
    this.status = HoldingsStatus.initial,
    List<Holding> holdings = const [],
    this.sortOption = HoldingSortOption.pnlDescending,
    this.summary = PortfolioSummary.empty,
    this.errorMessage,
  }) : holdings = List.unmodifiable(holdings);

  final HoldingsStatus status;
  final List<Holding> holdings;
  final HoldingSortOption sortOption;
  final PortfolioSummary summary;
  final String? errorMessage;

  static PortfolioSummary computeSummary({
    required List<Holding> holdings,
    required int Function(String symbol) ltpLookup,
  }) {
    var invested = 0;
    var current = 0;
    for (final h in holdings) {
      invested += h.investedValuePaise;
      current += h.currentValuePaise(ltpLookup(h.symbol));
    }
    final pnl = DecimalUtils.calculatePnlPaise(
      currentValuePaise: current,
      investedValuePaise: invested,
    );
    final pnlBps = DecimalUtils.calculatePercentageBps(
      numeratorPaise: pnl,
      denominatorPaise: invested,
    );
    return PortfolioSummary(
      totalInvestedPaise: invested,
      totalCurrentValuePaise: current,
      totalPnlPaise: pnl,
      totalPnlBps: pnlBps,
    );
  }

  HoldingsState copyWith({
    HoldingsStatus? status,
    List<Holding>? holdings,
    HoldingSortOption? sortOption,
    PortfolioSummary? summary,
    String? errorMessage,
  }) {
    return HoldingsState(
      status: status ?? this.status,
      holdings: holdings ?? this.holdings,
      sortOption: sortOption ?? this.sortOption,
      summary: summary ?? this.summary,
      errorMessage: errorMessage,
    );
  }

  @override
  List<Object?> get props => [status, holdings, sortOption, summary, errorMessage];
}
