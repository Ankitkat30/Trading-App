import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';

import 'package:trading_app_021/core/constants/app_constants.dart';

enum WalletStatus { initial, loading, loaded, error }

class WalletState extends Equatable {
  const WalletState({
    this.status = WalletStatus.initial,
    this.balancePaise = AppConstants.initialWalletBalancePaise,
    this.themeMode = ThemeMode.light,
    this.errorMessage,
  });

  final WalletStatus status;
  final int balancePaise;
  final ThemeMode themeMode;
  final String? errorMessage;

  WalletState copyWith({
    WalletStatus? status,
    int? balancePaise,
    ThemeMode? themeMode,
    String? errorMessage,
  }) {
    return WalletState(
      status: status ?? this.status,
      balancePaise: balancePaise ?? this.balancePaise,
      themeMode: themeMode ?? this.themeMode,
      errorMessage: errorMessage,
    );
  }

  @override
  List<Object?> get props => [status, balancePaise, themeMode, errorMessage];
}
