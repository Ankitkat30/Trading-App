import 'dart:async';

import 'package:flutter/material.dart';
import 'package:trading_app_021/core/error/app_exception.dart';
import 'package:trading_app_021/core/error/error_handler.dart';
import 'package:trading_app_021/features/wallet/data/datasources/wallet_local_data_source.dart';
import 'package:trading_app_021/features/wallet/domain/repositories/wallet_repository.dart';
import 'package:trading_app_021/shared/models/app_result.dart';

class WalletRepositoryImpl implements WalletRepository {
  WalletRepositoryImpl(this._localDataSource);

  final WalletLocalDataSource _localDataSource;
  final StreamController<int> _balanceController =
      StreamController<int>.broadcast();

  @override
  Future<AppResult<int>> getBalancePaise() async {
    try {
      final balance = _localDataSource.loadBalancePaise();
      return AppSuccess(balance);
    } catch (e) {
      return AppResultFailure(ErrorHandler.toFailure(e));
    }
  }

  @override
  Stream<int> watchBalancePaise() => _balanceController.stream;

  @override
  Future<AppResult<int>> deductFunds(int amountPaise) async {
    try {
      if (amountPaise <= 0) {
        throw const ValidationException('Deduction amount must be positive.');
      }
      final current = _localDataSource.loadBalancePaise();
      if (current < amountPaise) {
        throw const InsufficientBalanceException(
          'Insufficient wallet balance for this order.',
        );
      }
      final next = current - amountPaise;
      await _localDataSource.saveBalancePaise(next);
      _balanceController.add(next);
      return AppSuccess(next);
    } catch (e) {
      return AppResultFailure(ErrorHandler.toFailure(e));
    }
  }

  @override
  Future<AppResult<int>> creditFunds(int amountPaise) async {
    try {
      if (amountPaise <= 0) {
        throw const ValidationException('Credit amount must be positive.');
      }
      final current = _localDataSource.loadBalancePaise();
      final next = current + amountPaise;
      await _localDataSource.saveBalancePaise(next);
      _balanceController.add(next);
      return AppSuccess(next);
    } catch (e) {
      return AppResultFailure(ErrorHandler.toFailure(e));
    }
  }

  @override
  Future<AppResult<int>> restoreBalance(int balancePaise) async {
    try {
      await _localDataSource.saveBalancePaise(balancePaise);
      _balanceController.add(balancePaise);
      return AppSuccess(balancePaise);
    } catch (e) {
      return AppResultFailure(ErrorHandler.toFailure(e));
    }
  }

  @override
  ThemeMode getThemeMode() => _localDataSource.loadThemeMode();

  @override
  Future<void> setThemeMode(ThemeMode mode) =>
      _localDataSource.saveThemeMode(mode);

  Future<void> dispose() async {
    await _balanceController.close();
  }
}
