import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trading_app_021/core/constants/app_constants.dart';
import 'package:trading_app_021/features/holdings/domain/repositories/holdings_repository.dart';
import 'package:trading_app_021/features/wallet/domain/repositories/wallet_repository.dart';
import 'package:trading_app_021/features/wallet/presentation/cubit/wallet_state.dart';
import 'package:trading_app_021/shared/models/app_result.dart';

/// Manages wallet balance, fund additions, demo reset, and persisted theme preference.
class WalletCubit extends Cubit<WalletState> {
  WalletCubit({
    required WalletRepository walletRepository,
    required HoldingsRepository holdingsRepository,
  }) : _walletRepository = walletRepository,
       _holdingsRepository = holdingsRepository,
       super(const WalletState());

  final WalletRepository _walletRepository;
  final HoldingsRepository _holdingsRepository;
  StreamSubscription<int>? _balanceSubscription;

  Future<void> initialize() async {
    emit(state.copyWith(status: WalletStatus.loading));

    final themeMode = _walletRepository.getThemeMode();
    final result = await _walletRepository.getBalancePaise();
    result.when(
      success: (balance) {
        emit(
          state.copyWith(
            status: WalletStatus.loaded,
            balancePaise: balance,
            themeMode: themeMode,
          ),
        );
      },
      failure: (failure) {
        emit(
          state.copyWith(
            status: WalletStatus.error,
            themeMode: themeMode,
            errorMessage: failure.message,
          ),
        );
      },
    );

    await _balanceSubscription?.cancel();
    _balanceSubscription = _walletRepository.watchBalancePaise().listen((
      balance,
    ) {
      emit(
        state.copyWith(
          status: WalletStatus.loaded,
          balancePaise: balance,
        ),
      );
    });
  }

  Future<AppResult<int>> addFunds(int amountPaise) {
    return _walletRepository.creditFunds(amountPaise);
  }

  Future<void> resetDemoAccount() async {
    await _walletRepository.restoreBalance(
      AppConstants.initialWalletBalancePaise,
    );
    await _holdingsRepository.restoreHoldings(const []);
  }

  Future<void> toggleTheme() async {
    final nextMode = state.themeMode == ThemeMode.dark
        ? ThemeMode.light
        : ThemeMode.dark;
    emit(state.copyWith(themeMode: nextMode));
    await _walletRepository.setThemeMode(nextMode);
  }

  @override
  Future<void> close() async {
    await _balanceSubscription?.cancel();
    return super.close();
  }
}
