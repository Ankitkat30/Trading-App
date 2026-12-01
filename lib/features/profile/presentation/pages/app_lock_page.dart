import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:trading_app_021/app/router/route_names.dart';
import 'package:trading_app_021/app/theme/app_dimensions.dart';
import 'package:trading_app_021/app/theme/app_text_styles.dart';
import 'package:trading_app_021/features/holdings/presentation/cubit/holdings_cubit.dart';
import 'package:trading_app_021/features/orders/presentation/cubit/notification_cubit.dart';
import 'package:trading_app_021/features/orders/presentation/cubit/order_history_cubit.dart';
import 'package:trading_app_021/features/profile/presentation/cubit/auth_cubit.dart';
import 'package:trading_app_021/features/profile/presentation/cubit/auth_state.dart';
import 'package:trading_app_021/features/wallet/presentation/cubit/wallet_cubit.dart';
import 'package:trading_app_021/features/watchlist/presentation/cubit/watchlist_cubit.dart';

/// Upstox-style modern app lock screen with native 6-digit PIN input,
/// Forgot PIN (OTP reset), Biometric unlock, and Switch Account.
class AppLockPage extends StatelessWidget {
  const AppLockPage({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var pinInput = '';

    return BlocListener<AuthCubit, AuthState>(
      listenWhen: (prev, curr) => prev.status != curr.status,
      listener: (context, state) {
        if (state.status == AuthStatus.authenticated) {
          context.read<WatchlistCubit>().loadWatchlists();
          context.read<WalletCubit>().initialize();
          context.read<HoldingsCubit>().initialize();
          context.read<OrderHistoryCubit>().loadOrders();
          context.read<NotificationCubit>().initialize();
          context.go(RoutePaths.market);
        } else if (state.status == AuthStatus.loggedOut ||
            state.status == AuthStatus.otpSent) {
          context.go(RoutePaths.login);
        }
      },
      child: Scaffold(
        body: SafeArea(
          child: BlocBuilder<AuthCubit, AuthState>(
            builder: (context, state) {
              return SingleChildScrollView(
                padding: const EdgeInsets.all(AppDimensions.xl),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 28),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(18),
                        child: Image.asset(
                          'assets/images/app_logo.png',
                          width: 60,
                          height: 60,
                          errorBuilder: (_, _, _) => const Icon(
                            Icons.candlestick_chart_rounded,
                            size: 48,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppDimensions.xl),
                    const Text(
                      'Enter 6-Digit PIN',
                      style: AppTextStyles.headlineLarge,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Welcome back, +91 ${state.phoneNumber}',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.textTheme.bodyMedium?.color?.withValues(
                          alpha: 0.7,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppDimensions.xl),
                    TextFormField(
                      autofocus: true,
                      keyboardType: TextInputType.number,
                      maxLength: 6,
                      obscureText: true,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: InputDecoration(
                        labelText: '6-Digit Trading PIN',
                        hintText: 'Enter 6-digit PIN',
                        prefixIcon: const Icon(Icons.lock_outline_rounded),
                        errorText: state.errorMessage,
                      ),
                      onChanged: (val) {
                        pinInput = val;
                        if (val.length == 6) {
                          context.read<AuthCubit>().verifyPin(val);
                        }
                      },
                      onFieldSubmitted: (val) =>
                          context.read<AuthCubit>().verifyPin(val),
                    ),
                    const SizedBox(height: AppDimensions.sm),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () => context.read<AuthCubit>().forgotPin(),
                        child: const Text('Forgot PIN?'),
                      ),
                    ),
                    const SizedBox(height: AppDimensions.md),
                    SizedBox(
                      height: 52,
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: () =>
                            context.read<AuthCubit>().verifyPin(pinInput),
                        child: const Text(
                          'Unlock',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 16,
                          ),
                        ),
                      ),
                    ),
                    if (state.biometricEnabled) ...[
                      const SizedBox(height: AppDimensions.md),
                      SizedBox(
                        height: 50,
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onPressed: () =>
                              context.read<AuthCubit>().unlockWithBiometrics(),
                          icon: const Icon(Icons.fingerprint_rounded),
                          label: const Text('Unlock with Biometrics'),
                        ),
                      ),
                    ],
                    const SizedBox(height: AppDimensions.xl),
                    Center(
                      child: TextButton(
                        onPressed: () => context.read<AuthCubit>().logout(),
                        child: const Text('Switch Account / Logout'),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
