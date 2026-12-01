import 'dart:async';

import 'package:trading_app_021/core/error/app_exception.dart';
import 'package:trading_app_021/core/error/error_handler.dart';
import 'package:trading_app_021/core/utils/decimal_utils.dart';
import 'package:trading_app_021/features/holdings/data/datasources/holdings_local_data_source.dart';
import 'package:trading_app_021/features/holdings/data/models/holding_model.dart';
import 'package:trading_app_021/features/holdings/domain/entities/holding.dart';
import 'package:trading_app_021/features/holdings/domain/repositories/holdings_repository.dart';
import 'package:trading_app_021/shared/models/app_result.dart';

class HoldingsRepositoryImpl implements HoldingsRepository {
  HoldingsRepositoryImpl(this._localDataSource);

  final HoldingsLocalDataSource _localDataSource;
  final StreamController<List<Holding>> _holdingsController =
      StreamController<List<Holding>>.broadcast();

  @override
  Future<AppResult<List<Holding>>> getHoldings() async {
    try {
      final list = _localDataSource.loadHoldings();
      return AppSuccess(List.unmodifiable(list));
    } catch (e) {
      return AppResultFailure(ErrorHandler.toFailure(e));
    }
  }

  @override
  Stream<List<Holding>> watchHoldings() => _holdingsController.stream;

  @override
  Future<AppResult<Holding?>> getHoldingForSymbol(String symbol) async {
    try {
      final upper = symbol.toUpperCase();
      final list = _localDataSource.loadHoldings();
      final match = list.where((h) => h.symbol == upper).firstOrNull;
      return AppSuccess(match);
    } catch (e) {
      return AppResultFailure(ErrorHandler.toFailure(e));
    }
  }

  @override
  Future<AppResult<List<Holding>>> applyBuy({
    required String symbol,
    required String companyName,
    required int quantity,
    required int executionPricePaise,
  }) async {
    try {
      if (quantity <= 0 || executionPricePaise <= 0) {
        throw const ValidationException(
          'Quantity and execution price must be positive.',
        );
      }
      final upper = symbol.toUpperCase();
      final current = _localDataSource.loadHoldings();
      final index = current.indexWhere((h) => h.symbol == upper);

      final List<HoldingModel> updated;
      if (index == -1) {
        updated = [
          ...current,
          HoldingModel(
            symbol: upper,
            companyName: companyName,
            quantity: quantity,
            averagePricePaise: executionPricePaise,
          ),
        ];
      } else {
        final existing = current[index];
        final newAvg = DecimalUtils.calculateWeightedAveragePricePaise(
          existingQty: existing.quantity,
          existingAvgPricePaise: existing.averagePricePaise,
          addedQty: quantity,
          addedPricePaise: executionPricePaise,
        );
        final nextHolding = HoldingModel(
          symbol: upper,
          companyName: existing.companyName,
          quantity: existing.quantity + quantity,
          averagePricePaise: newAvg,
        );
        updated = [...current]..[index] = nextHolding;
      }

      await _localDataSource.saveHoldings(updated);
      final unmodifiable = List<Holding>.unmodifiable(updated);
      _holdingsController.add(unmodifiable);
      return AppSuccess(unmodifiable);
    } catch (e) {
      return AppResultFailure(ErrorHandler.toFailure(e));
    }
  }

  @override
  Future<AppResult<List<Holding>>> applySell({
    required String symbol,
    required int quantity,
  }) async {
    try {
      if (quantity <= 0) {
        throw const ValidationException('Sell quantity must be positive.');
      }
      final upper = symbol.toUpperCase();
      final current = _localDataSource.loadHoldings();
      final index = current.indexWhere((h) => h.symbol == upper);

      if (index == -1) {
        throw InsufficientHoldingsException(
          'You do not hold any shares of $upper.',
        );
      }

      final existing = current[index];
      if (quantity > existing.quantity) {
        throw InsufficientHoldingsException(
          'Cannot sell $quantity shares of $upper. Available: ${existing.quantity}.',
        );
      }

      final remainingQty = existing.quantity - quantity;
      final List<HoldingModel> updated;
      if (remainingQty == 0) {
        updated = current.where((h) => h.symbol != upper).toList();
      } else {
        updated = [...current]
          ..[index] = HoldingModel(
            symbol: existing.symbol,
            companyName: existing.companyName,
            quantity: remainingQty,
            averagePricePaise: existing.averagePricePaise,
          );
      }

      await _localDataSource.saveHoldings(updated);
      final unmodifiable = List<Holding>.unmodifiable(updated);
      _holdingsController.add(unmodifiable);
      return AppSuccess(unmodifiable);
    } catch (e) {
      return AppResultFailure(ErrorHandler.toFailure(e));
    }
  }

  @override
  Future<AppResult<void>> restoreHoldings(List<Holding> holdings) async {
    try {
      final models = holdings
          .map(HoldingModel.fromEntity)
          .toList(growable: false);
      await _localDataSource.saveHoldings(models);
      _holdingsController.add(List.unmodifiable(models));
      return const AppSuccess(null);
    } catch (e) {
      return AppResultFailure(ErrorHandler.toFailure(e));
    }
  }

  Future<void> dispose() async {
    await _holdingsController.close();
  }
}
