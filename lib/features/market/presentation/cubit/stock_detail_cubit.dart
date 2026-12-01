import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:trading_app_021/core/constants/stock_constants.dart';
import 'package:trading_app_021/features/market/domain/entities/stock_price.dart';
import 'package:trading_app_021/features/market/domain/repositories/market_repository.dart';
import 'package:trading_app_021/features/market/presentation/widgets/stock_price_chart.dart';

class StockDetailState extends Equatable {
  StockDetailState({
    required this.timeframe,
    required this.livePrice,
    List<int> intradayPoints = const [],
    this.scrubIndex,
  }) : intradayPoints = List.unmodifiable(intradayPoints);

  final ChartTimeframe timeframe;
  final StockPrice livePrice;
  final List<int> intradayPoints;
  final int? scrubIndex;

  StockDetailState copyWith({
    ChartTimeframe? timeframe,
    StockPrice? livePrice,
    List<int>? intradayPoints,
    int? scrubIndex,
    bool clearScrub = false,
  }) {
    return StockDetailState(
      timeframe: timeframe ?? this.timeframe,
      livePrice: livePrice ?? this.livePrice,
      intradayPoints: intradayPoints ?? this.intradayPoints,
      scrubIndex: clearScrub ? null : (scrubIndex ?? this.scrubIndex),
    );
  }

  @override
  List<Object?> get props => [timeframe, livePrice, intradayPoints, scrubIndex];
}

class StockDetailCubit extends Cubit<StockDetailState> {
  StockDetailCubit({
    required Stock stock,
    required MarketRepository marketRepository,
  }) : _stock = stock,
       _marketRepository = marketRepository,
       super(
         StockDetailState(
           timeframe: ChartTimeframe.day1,
           livePrice:
               marketRepository.getStockPrice(stock.symbol) ??
               StockPrice.initial(
                 symbol: stock.symbol,
                 initialPricePaise: stock.initialPricePaise,
               ),
         ),
       );

  final Stock _stock;
  final MarketRepository _marketRepository;
  StreamSubscription<StockPrice>? _subscription;

  void initialize() {
    final seedPoints = StockPriceChart.buildSeries(
      symbol: _stock.symbol,
      openPricePaise: state.livePrice.openPricePaise,
      currentLtpPaise: state.livePrice.ltpPaise,
      timeframe: ChartTimeframe.day1,
      liveIntradayPoints: const [],
    );
    emit(state.copyWith(intradayPoints: seedPoints));

    _subscription = _marketRepository.watchStockPrice(_stock.symbol).listen((
      price,
    ) {
      final updated = [...state.intradayPoints, price.ltpPaise];
      if (updated.length > 48) {
        updated.removeAt(0);
      }
      emit(state.copyWith(livePrice: price, intradayPoints: updated));
    });
  }

  void setTimeframe(ChartTimeframe timeframe) {
    emit(state.copyWith(timeframe: timeframe, clearScrub: true));
  }

  void setScrubIndex(int? index) {
    emit(state.copyWith(scrubIndex: index, clearScrub: index == null));
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
