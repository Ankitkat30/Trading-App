import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:trading_app_021/app/router/route_names.dart';
import 'package:trading_app_021/app/theme/app_colors.dart';
import 'package:trading_app_021/app/theme/app_dimensions.dart';
import 'package:trading_app_021/app/theme/app_text_styles.dart';
import 'package:trading_app_021/core/utils/app_snackbar.dart';
import 'package:trading_app_021/core/utils/currency_formatter.dart';
import 'package:trading_app_021/core/widgets/app_confirm_dialog.dart';
import 'package:trading_app_021/features/market/presentation/cubit/market_cubit.dart';
import 'package:trading_app_021/features/market/presentation/cubit/market_state.dart';
import 'package:trading_app_021/features/profile/presentation/cubit/auth_cubit.dart';
import 'package:trading_app_021/features/profile/presentation/cubit/auth_state.dart';
import 'package:trading_app_021/features/profile/presentation/widgets/add_funds_bottom_sheet.dart';
import 'package:trading_app_021/features/profile/presentation/widgets/pin_setup_dialog.dart';
import 'package:trading_app_021/features/wallet/presentation/cubit/wallet_cubit.dart';
import 'package:trading_app_021/features/wallet/presentation/cubit/wallet_state.dart';

/// Upstox-style trader profile, funds, security (Biometric/PIN), and logout screen.
class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppDimensions.lg),
          children: [
            const _ProfileHeaderCard(),
            const SizedBox(height: AppDimensions.lg),
            BlocSelector<WalletCubit, WalletState, int>(
              selector: (state) => state.balancePaise,
              builder: (context, balance) {
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppDimensions.lg),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Available Funds',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.textTheme.bodySmall?.color
                                      ?.withValues(alpha: 0.7),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                CurrencyFormatter.formatInr(balance),
                                style: AppTextStyles.priceLarge,
                              ),
                            ],
                          ),
                        ),
                        FilledButton.icon(
                          onPressed: () => showModalBottomSheet<void>(
                            context: context,
                            useRootNavigator: true,
                            isScrollControlled: true,
                            useSafeArea: true,
                            builder: (_) => AddFundsBottomSheet(
                              currentBalancePaise: balance,
                              parentContext: context,
                            ),
                          ),
                          icon: const Icon(Icons.add_rounded, size: 18),
                          label: const Text('Add Funds'),
                          style: FilledButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: AppDimensions.md),
            Card(
              child: Column(
                children: [
                  BlocSelector<AuthCubit, AuthState, bool>(
                    selector: (state) => state.biometricEnabled,
                    builder: (context, bioEnabled) {
                      return SwitchListTile(
                        secondary: const Icon(Icons.fingerprint_rounded),
                        title: const Text('Biometric Unlock'),
                        subtitle: const Text(
                          'Use Face ID / Touch ID to unlock 021 Trade',
                        ),
                        value: bioEnabled,
                        onChanged: (val) => _toggleBiometric(context, val),
                      );
                    },
                  ),
                  const Divider(),
                  ListTile(
                    leading: const Icon(Icons.pin_outlined),
                    title: const Text('6-Digit Trading PIN'),
                    subtitle: const Text('Set or update your login PIN'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => _updatePin(context),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppDimensions.md),
            Card(
              child: Column(
                children: [
                  BlocSelector<WalletCubit, WalletState, ThemeMode>(
                    selector: (state) => state.themeMode,
                    builder: (context, mode) {
                      return SwitchListTile(
                        secondary: const Icon(Icons.dark_mode_outlined),
                        title: const Text('Dark Theme'),
                        subtitle: const Text(
                          'Switch between light and dark terminal UI',
                        ),
                        value: mode == ThemeMode.dark,
                        onChanged: (_) =>
                            context.read<WalletCubit>().toggleTheme(),
                      );
                    },
                  ),
                  const Divider(),
                  BlocSelector<MarketCubit, MarketState, bool>(
                    selector: (state) => state.isStressMode,
                    builder: (context, isStress) {
                      return SwitchListTile(
                        secondary: const Icon(Icons.speed_rounded),
                        title: const Text('Stress Mode (50+ ticks/sec)'),
                        subtitle: const Text(
                          'High-frequency market feed simulation',
                        ),
                        value: isStress,
                        onChanged: (val) =>
                            context.read<MarketCubit>().toggleStressMode(val),
                      );
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppDimensions.lg),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: () => _confirmReset(context),
              icon: const Icon(Icons.restart_alt_rounded),
              label: const Text('Reset Demo Capital (₹10,00,000)'),
            ),
            const SizedBox(height: AppDimensions.md),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: theme.colorScheme.error,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: () => _confirmLogout(context),
              icon: const Icon(Icons.logout_rounded),
              label: const Text(
                'Logout',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _toggleBiometric(BuildContext context, bool enable) async {
    final ok = await context.read<AuthCubit>().authenticateAndSetBiometric(
      enable,
    );
    if (!context.mounted) return;
    if (enable && ok) {
      AppSnackBar.show(context, 'Biometric unlock enabled');
    } else if (enable && !ok) {
      AppSnackBar.show(
        context,
        'Biometric authentication failed or unavailable on this device',
        isError: true,
      );
    }
  }

  Future<void> _updatePin(BuildContext context) async {
    final pin = await PinSetupDialog.show(context);
    if (pin != null && context.mounted) {
      await context.read<AuthCubit>().updatePin(pin);
      if (context.mounted) {
        AppSnackBar.show(context, '6-digit PIN updated');
      }
    }
  }

  Future<void> _confirmReset(BuildContext context) async {
    final confirmed = await AppConfirmDialog.show(
      context,
      icon: Icons.restart_alt_rounded,
      iconColor: Theme.of(context).colorScheme.secondary,
      title: 'Reset Demo Account?',
      message:
          'This will restore your wallet balance to ₹10,00,000.00 and clear your current holdings.',
      confirmLabel: 'Reset',
    );

    if (confirmed && context.mounted) {
      await context.read<WalletCubit>().resetDemoAccount();
      if (context.mounted) {
        AppSnackBar.show(context, 'Demo account reset to ₹10,00,000');
      }
    }
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final confirmed = await AppConfirmDialog.show(
      context,
      icon: Icons.logout_rounded,
      iconColor: Theme.of(context).colorScheme.error,
      title: 'Logout from 021 Trade?',
      message:
          'You will be signed out of your current session and asked to verify your mobile number again.',
      confirmLabel: 'Logout',
      isDestructive: true,
    );

    if (confirmed && context.mounted) {
      await context.read<AuthCubit>().logout();
      if (context.mounted) {
        context.go(RoutePaths.splash);
      }
    }
  }
}

class _ProfileHeaderCard extends StatelessWidget {
  const _ProfileHeaderCard();

  @override
  Widget build(BuildContext context) {
    return BlocSelector<AuthCubit, AuthState, String>(
      selector: (state) => state.phoneNumber,
      builder: (context, phone) {
        return Container(
          padding: const EdgeInsets.all(AppDimensions.lg),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF0F172A), Color(0xFF1E293B)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 26,
                backgroundColor: AppColors.accentBlue.withValues(alpha: 0.25),
                child: const Text(
                  '021',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: AppDimensions.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '021 Demo Trader',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      phone.isNotEmpty
                          ? 'Client ID: TRD-021 • +91 $phone'
                          : 'Client ID: TRD-021 • NSE Equity',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
