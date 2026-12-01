import 'package:flutter/material.dart';

import 'package:trading_app_021/core/constants/app_constants.dart';
import 'package:trading_app_021/core/services/persistence_service.dart';

class WalletLocalDataSource {
  WalletLocalDataSource(this._persistence);

  final PersistenceService _persistence;

  int loadBalancePaise() {
    final stored = _persistence.readInt(
      AppConstants.walletBox,
      AppConstants.walletBalanceKey,
    );
    if (stored == null || stored < 0) {
      return AppConstants.initialWalletBalancePaise;
    }
    return stored;
  }

  Future<void> saveBalancePaise(int balancePaise) async {
    await _persistence.writeInt(
      AppConstants.walletBox,
      AppConstants.walletBalanceKey,
      balancePaise,
    );
  }

  ThemeMode loadThemeMode() {
    final saved = _persistence.getSettingString(AppConstants.themeModeKey);
    return saved == 'dark' ? ThemeMode.dark : ThemeMode.light;
  }

  Future<void> saveThemeMode(ThemeMode mode) async {
    await _persistence.setSettingString(
      AppConstants.themeModeKey,
      mode == ThemeMode.dark ? 'dark' : 'light',
    );
  }
}
