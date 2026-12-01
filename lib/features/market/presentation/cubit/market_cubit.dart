import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:trading_app_021/core/constants/market_constants.dart';
import 'package:trading_app_021/features/market/domain/entities/stock_price.dart';
import 'package:trading_app_021/features/market/domain/repositories/market_repository.dart';
import 'package:trading_app_021/features/market/domain/usecases/get_stocks.dart';
import 'package:trading_app_021/features/market/domain/usecases/watch_market_prices.dart';
import 'package:trading_app_021/features/market/presentation/cubit/market_state.dart';

/// Manages live market prices and stress-mode diagnostics for the app.
class MarketCubit extends Cubit<MarketState> {
  MarketCubit({
    required MarketRepository marketRepository,
    required GetStocks getStocks,
    required WatchMarketPrices watchMarketPrices,
  }) : _marketRepository = marketRepository,
       _getStocks = getStocks,
       _watchMarketPrices = watchMarketPrices,
       super(MarketState());

  final MarketRepository _marketRepository;
  final GetStocks _getStocks;
  final WatchMarketPrices _watchMarketPrices;
  StreamSubscription<Map<String, StockPrice>>? _priceSubscription;

  void initialize() {
    emit(state.copyWith(status: MarketStatus.loading));
    try {
      final stocks = _getStocks();
      final initialPrices = _marketRepository.getCurrentPrices();
      emit(
        state.copyWith(
          status: MarketStatus.loaded,
          stocks: stocks,
          prices: initialPrices,
          isStressMode: _marketRepository.isStressMode,
          ticksPerSecond: _marketRepository.ticksPerSecond,
        ),
      );

      _priceSubscription?.cancel();
      _priceSubscription = _watchMarketPrices().listen(
        (prices) {
          emit(
            state.copyWith(
              status: MarketStatus.loaded,
              prices: prices,
              isStressMode: _marketRepository.isStressMode,
              ticksPerSecond: _marketRepository.ticksPerSecond,
            ),
          );
        },
        onError: (Object error) {
          emit(
            state.copyWith(
              status: MarketStatus.error,
              errorMessage: 'Market data stream error: $error',
            ),
          );
        },
      );
    } catch (e) {
      emit(
        state.copyWith(
          status: MarketStatus.error,
          errorMessage: 'Failed to load market data: $e',
        ),
      );
    }
  }

  void setExchange(Exchange exchange) {
    if (state.selectedExchange == exchange) return;
    emit(state.copyWith(selectedExchange: exchange));
  }

  void toggleStressMode(bool enabled) {
    _marketRepository.setStressMode(enabled);
    emit(
      state.copyWith(
        isStressMode: _marketRepository.isStressMode,
        ticksPerSecond: _marketRepository.ticksPerSecond,
      ),
    );
  }

  @override
  Future<void> close() async {
    await _priceSubscription?.cancel();
    return super.close();
  }
}
