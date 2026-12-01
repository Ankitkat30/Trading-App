import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:trading_app_021/app/router/route_names.dart';
import 'package:trading_app_021/app/theme/app_colors.dart';
import 'package:trading_app_021/app/theme/app_dimensions.dart';
import 'package:trading_app_021/app/theme/app_text_styles.dart';
import 'package:trading_app_021/core/constants/app_constants.dart';
import 'package:trading_app_021/core/utils/app_snackbar.dart';
import 'package:trading_app_021/features/holdings/presentation/cubit/holdings_cubit.dart';
import 'package:trading_app_021/features/orders/presentation/cubit/notification_cubit.dart';
import 'package:trading_app_021/features/orders/presentation/cubit/order_history_cubit.dart';
import 'package:trading_app_021/features/profile/presentation/cubit/auth_cubit.dart';
import 'package:trading_app_021/features/profile/presentation/cubit/auth_state.dart';
import 'package:trading_app_021/features/wallet/presentation/cubit/wallet_cubit.dart';
import 'package:trading_app_021/features/watchlist/presentation/cubit/watchlist_cubit.dart';

/// Multi-step Upstox-style onboarding/login flow:
/// 1. 10-digit Indian Mobile Number
/// 2. OTP Verification (demo OTP: 123456)
/// 3. Security Setup (6-digit PIN + optional Biometric unlock)
class LoginPage extends StatelessWidget {
  const LoginPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AuthCubit, AuthState>(
      listenWhen: (prev, curr) => curr.status == AuthStatus.authenticated,
      listener: (context, state) {
        if (state.status == AuthStatus.authenticated) {
          context.read<WatchlistCubit>().loadWatchlists();
          context.read<WalletCubit>().initialize();
          context.read<HoldingsCubit>().initialize();
          context.read<OrderHistoryCubit>().loadOrders();
          context.read<NotificationCubit>().initialize();
          context.go(RoutePaths.market);
        }
      },
      builder: (context, state) {
        return Scaffold(
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppDimensions.xl),
              child: switch (state.status) {
                AuthStatus.loggedOut => _PhoneStep(error: state.errorMessage),
                AuthStatus.otpSent => _OtpStep(
                  phone: state.phoneNumber,
                  error: state.errorMessage,
                ),
                AuthStatus.needsSecuritySetup => _SecuritySetupStep(
                  error: state.errorMessage,
                ),
                AuthStatus.locked ||
                AuthStatus.authenticated => const SizedBox.shrink(),
              },
            ),
          ),
        );
      },
    );
  }
}

class _PhoneStep extends StatelessWidget {
  const _PhoneStep({this.error});

  final String? error;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var phoneInput = '';
    final formKey = GlobalKey<FormState>();

    return Form(
      key: formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 32),
          Align(
            alignment: Alignment.centerLeft,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: Image.asset(
                'assets/images/app_logo.png',
                width: 64,
                height: 64,
                errorBuilder: (_, _, _) => const Icon(
                  Icons.candlestick_chart_rounded,
                  size: 48,
                ),
              ),
            ),
          ),
          const SizedBox(height: AppDimensions.xl),
          const Text(
            'Welcome to 021 Trade',
            style: AppTextStyles.headlineLarge,
          ),
          const SizedBox(height: 6),
          Text(
            'Enter your mobile number to continue',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.textTheme.bodyMedium?.color?.withValues(alpha: 0.7),
            ),
          ),
          const SizedBox(height: AppDimensions.xl),
          TextFormField(
            autofocus: true,
            keyboardType: TextInputType.phone,
            maxLength: 10,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: InputDecoration(
              labelText: 'Mobile Number',
              hintText: '9876543210',
              prefixText: '+91 ',
              prefixIcon: const Icon(Icons.phone_android_rounded),
              errorText: error,
            ),
            validator: context.read<AuthCubit>().validatePhone,
            onChanged: (val) => phoneInput = val,
            onFieldSubmitted: (_) {
              if (formKey.currentState?.validate() ?? false) {
                context.read<AuthCubit>().submitPhoneNumber(phoneInput);
              }
            },
          ),
          const SizedBox(height: AppDimensions.lg),
          SizedBox(
            height: 52,
            child: FilledButton(
              style: FilledButton.styleFrom(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: () {
                if (formKey.currentState?.validate() ?? false) {
                  context.read<AuthCubit>().submitPhoneNumber(phoneInput);
                }
              },
              child: const Text(
                'Get OTP',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _OtpStep extends StatelessWidget {
  const _OtpStep({required this.phone, this.error});

  final String phone;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var otpInput = '';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: IconButton(
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: () => context.read<AuthCubit>().backToPhoneEntry(),
          ),
        ),
        const SizedBox(height: AppDimensions.lg),
        const Text('Verify OTP', style: AppTextStyles.headlineLarge),
        const SizedBox(height: 6),
        Text(
          'Enter the 6-digit OTP sent to +91 $phone',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.textTheme.bodyMedium?.color?.withValues(alpha: 0.7),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Demo OTP: ${AppConstants.demoOtp}',
          style: AppTextStyles.bodySmall.copyWith(
            color: theme.colorScheme.secondary,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: AppDimensions.xl),
        TextFormField(
          autofocus: true,
          keyboardType: TextInputType.number,
          maxLength: 6,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: InputDecoration(
            labelText: '6-Digit OTP',
            hintText: AppConstants.demoOtp,
            prefixIcon: const Icon(Icons.sms_outlined),
            errorText: error,
          ),
          onChanged: (val) => otpInput = val,
          onFieldSubmitted: (val) =>
              context.read<AuthCubit>().verifyOtp(val),
        ),
        const SizedBox(height: AppDimensions.lg),
        SizedBox(
          height: 52,
          child: FilledButton(
            style: FilledButton.styleFrom(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: () => context.read<AuthCubit>().verifyOtp(otpInput),
            child: const Text(
              'Verify & Continue',
              style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
            ),
          ),
        ),
      ],
    );
  }
}

class _SecuritySetupStep extends StatelessWidget {
  const _SecuritySetupStep({this.error});

  final String? error;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var pinInput = '';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 24),
        Container(
          width: 56,
          height: 56,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppColors.accentBlue.withValues(alpha: 0.12),
            shape: BoxShape.circle,
          ),
          child: Icon(
            Icons.shield_outlined,
            size: 28,
            color: theme.colorScheme.secondary,
          ),
        ),
        const SizedBox(height: AppDimensions.lg),
        const Text(
          'Secure Your Account',
          style: AppTextStyles.headlineLarge,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 6),
        Text(
          'Set a 6-digit trading PIN and enable biometric unlock for fast access.',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.textTheme.bodyMedium?.color?.withValues(alpha: 0.7),
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppDimensions.xl),
        TextFormField(
          autofocus: true,
          keyboardType: TextInputType.number,
          maxLength: 6,
          obscureText: true,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: InputDecoration(
            labelText: 'Create 6-Digit PIN',
            hintText: '••••••',
            prefixIcon: const Icon(Icons.lock_outline_rounded),
            errorText: error,
          ),
          onChanged: (val) => pinInput = val,
        ),
        const SizedBox(height: AppDimensions.md),
        BlocSelector<AuthCubit, AuthState, bool>(
          selector: (state) => state.setupBiometricEnabled,
          builder: (context, bioEnabled) {
            return Card(
              child: SwitchListTile(
                secondary: const Icon(Icons.fingerprint_rounded),
                title: const Text('Enable Biometric Unlock'),
                subtitle: const Text(
                  'Recommended for quick Face ID / Touch ID',
                ),
                value: bioEnabled,
                onChanged: (val) async {
                  final ok = await context
                      .read<AuthCubit>()
                      .authenticateSetupBiometric(val);
                  if (val && !ok && context.mounted) {
                    AppSnackBar.show(
                      context,
                      'Biometric authentication failed or unavailable on this device',
                      isError: true,
                    );
                  }
                },
              ),
            );
          },
        ),
        const SizedBox(height: AppDimensions.xl),
        SizedBox(
          height: 52,
          child: FilledButton(
            style: FilledButton.styleFrom(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: () {
              context.read<AuthCubit>().completeSecuritySetup(pin: pinInput);
            },
            child: const Text(
              'Start Trading',
              style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
            ),
          ),
        ),
      ],
    );
  }
}
