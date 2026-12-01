import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trading_app_021/core/constants/stock_constants.dart';
import 'package:trading_app_021/features/holdings/domain/entities/holding.dart';
import 'package:trading_app_021/features/holdings/domain/repositories/holdings_repository.dart';
import 'package:trading_app_021/features/holdings/presentation/cubit/holdings_state.dart';
import 'package:trading_app_021/features/market/domain/entities/stock_price.dart';
import 'package:trading_app_021/features/market/domain/repositories/market_repository.dart';

/// Manages portfolio holdings, real-time aggregate P&L, and deterministic sorting.
class HoldingsCubit extends Cubit<HoldingsState> {
  HoldingsCubit({
    required HoldingsRepository holdingsRepository,
    required MarketRepository marketRepository,
  }) : _holdingsRepository = holdingsRepository,
       _marketRepository = marketRepository,
       super(HoldingsState());

  final HoldingsRepository _holdingsRepository;
  final MarketRepository _marketRepository;

  StreamSubscription<List<Holding>>? _holdingsSubscription;
  StreamSubscription<Map<String, StockPrice>>? _pricesSubscription;

  List<Holding> _rawHoldings = const [];
  final Map<String, int> _lastObservedHeldPrices = {};

  Future<void> initialize() async {
    emit(state.copyWith(status: HoldingsStatus.loading));
    final result = await _holdingsRepository.getHoldings();
    result.when(
      success: (holdings) {
        _rawHoldings = holdings;
        _syncObservedPrices(_marketRepository.getCurrentPrices());
        _emitSortedAndSummarized(status: HoldingsStatus.loaded);
      },
      failure: (failure) {
        emit(
          state.copyWith(
            status: HoldingsStatus.error,
            errorMessage: failure.message,
          ),
        );
      },
    );

    await _holdingsSubscription?.cancel();
    _holdingsSubscription = _holdingsRepository.watchHoldings().listen((
      holdings,
    ) {
      _rawHoldings = holdings;
      _syncObservedPrices(_marketRepository.getCurrentPrices());
      _emitSortedAndSummarized(status: HoldingsStatus.loaded);
    });

    await _pricesSubscription?.cancel();
    _pricesSubscription = _marketRepository.watchAllPrices().listen((prices) {
      if (_rawHoldings.isEmpty) return;

      // Skip emission if no held stock changed price.
      var anyHeldChanged = false;
      for (final h in _rawHoldings) {
        final nextLtp = prices[h.symbol]?.ltpPaise;
        if (nextLtp != null && _lastObservedHeldPrices[h.symbol] != nextLtp) {
          anyHeldChanged = true;
          break;
        }
      }
      if (!anyHeldChanged) return;

      _syncObservedPrices(prices);
      _emitSortedAndSummarized(status: HoldingsStatus.loaded);
    });
  }

  void setSortOption(HoldingSortOption option) {
    if (state.sortOption == option) return;
    _emitSortedAndSummarized(
      status: HoldingsStatus.loaded,
      sortOption: option,
    );
  }

  void _syncObservedPrices(Map<String, StockPrice> prices) {
    _lastObservedHeldPrices.clear();
    for (final h in _rawHoldings) {
      final ltp =
          prices[h.symbol]?.ltpPaise ??
          StockConstants.findBySymbol(h.symbol)?.initialPricePaise ??
          h.averagePricePaise;
      _lastObservedHeldPrices[h.symbol] = ltp;
    }
  }

  int _ltpFor(String symbol) {
    return _lastObservedHeldPrices[symbol] ??
        _marketRepository.getStockPrice(symbol)?.ltpPaise ??
        StockConstants.findBySymbol(symbol)?.initialPricePaise ??
        0;
  }

  void _emitSortedAndSummarized({
    required HoldingsStatus status,
    HoldingSortOption? sortOption,
  }) {
    final activeSort = sortOption ?? state.sortOption;
    final sorted = _sortHoldings(_rawHoldings, activeSort);
    final summary = HoldingsState.computeSummary(
      holdings: sorted,
      ltpLookup: _ltpFor,
    );

    emit(
      state.copyWith(
        status: status,
        holdings: sorted,
        sortOption: activeSort,
        summary: summary,
      ),
    );
  }

  List<Holding> _sortHoldings(
    List<Holding> input,
    HoldingSortOption sortOption,
  ) {
    final copy = List<Holding>.from(input);
    copy.sort((a, b) {
      final cmp = switch (sortOption) {
        HoldingSortOption.pnlDescending =>
          b.unrealizedPnlPaise(_ltpFor(b.symbol)).compareTo(
            a.unrealizedPnlPaise(_ltpFor(a.symbol)),
          ),
        HoldingSortOption.symbol => a.symbol.compareTo(b.symbol),
        HoldingSortOption.marketValueDescending =>
          b.currentValuePaise(_ltpFor(b.symbol)).compareTo(
            a.currentValuePaise(_ltpFor(a.symbol)),
          ),
      };
      // Deterministic tie-breaker for equal P&L or equal market value.
      return cmp != 0 ? cmp : a.symbol.compareTo(b.symbol);
    });
    return copy;
  }

  @override
  Future<void> close() async {
    await _holdingsSubscription?.cancel();
    await _pricesSubscription?.cancel();
    return super.close();
  }
}
