import 'package:flutter/material.dart';

import 'package:trading_app_021/shared/models/app_result.dart';

/// Contract for managing the simulated trading wallet (in integer paise) and theme preference.
abstract interface class WalletRepository {
  Future<AppResult<int>> getBalancePaise();
  Stream<int> watchBalancePaise();
  Future<AppResult<int>> deductFunds(int amountPaise);
  Future<AppResult<int>> creditFunds(int amountPaise);
  Future<AppResult<int>> restoreBalance(int balancePaise);
  ThemeMode getThemeMode();
  Future<void> setThemeMode(ThemeMode mode);
}
