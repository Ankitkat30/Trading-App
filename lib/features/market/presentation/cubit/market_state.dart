import 'package:equatable/equatable.dart';

import 'package:trading_app_021/core/constants/market_constants.dart';
import 'package:trading_app_021/core/constants/stock_constants.dart';
import 'package:trading_app_021/features/market/domain/entities/stock_price.dart';

enum MarketStatus { initial, loading, loaded, error }

class MarketState extends Equatable {
  MarketState({
    this.status = MarketStatus.initial,
    List<Stock> stocks = const [],
    Map<String, StockPrice> prices = const {},
    this.isStressMode = false,
    this.ticksPerSecond = 0,
    this.selectedExchange = Exchange.nse,
    this.errorMessage,
  }) : stocks = List.unmodifiable(stocks),
       prices = Map.unmodifiable(prices);

  final MarketStatus status;
  final List<Stock> stocks;
  final Map<String, StockPrice> prices;
  final bool isStressMode;
  final int ticksPerSecond;
  final Exchange selectedExchange;
  final String? errorMessage;

  int get advancersCount =>
      prices.values.where((p) => p.dayChangePaise > 0).length;

  int get declinersCount =>
      prices.values.where((p) => p.dayChangePaise < 0).length;

  MarketState copyWith({
    MarketStatus? status,
    List<Stock>? stocks,
    Map<String, StockPrice>? prices,
    bool? isStressMode,
    int? ticksPerSecond,
    Exchange? selectedExchange,
    String? errorMessage,
  }) {
    return MarketState(
      status: status ?? this.status,
      stocks: stocks ?? this.stocks,
      prices: prices ?? this.prices,
      isStressMode: isStressMode ?? this.isStressMode,
      ticksPerSecond: ticksPerSecond ?? this.ticksPerSecond,
      selectedExchange: selectedExchange ?? this.selectedExchange,
      errorMessage: errorMessage,
    );
  }

  @override
  List<Object?> get props => [
    status,
    stocks,
    prices,
    isStressMode,
    ticksPerSecond,
    selectedExchange,
    errorMessage,
  ];
}
