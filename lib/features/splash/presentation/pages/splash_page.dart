import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:trading_app_021/app/router/route_names.dart';
import 'package:trading_app_021/app/theme/app_colors.dart';
import 'package:trading_app_021/app/theme/app_text_styles.dart';
import 'package:trading_app_021/core/constants/app_constants.dart';
import 'package:trading_app_021/features/profile/presentation/cubit/auth_cubit.dart';
import 'package:trading_app_021/features/profile/presentation/cubit/auth_state.dart';

/// Branded splash screen with declarative entrance animation and auto-navigation.
class SplashPage extends StatelessWidget {
  const SplashPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.primaryNavy,
      body: SafeArea(
        child: Center(
          child: TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0.0, end: 1.0),
            duration: const Duration(milliseconds: 1100),
            curve: Curves.easeOutCubic,
            onEnd: () {
              if (context.mounted) {
                final status = context.read<AuthCubit>().state.status;
                final nextRoute = switch (status) {
                  AuthStatus.authenticated => RoutePaths.market,
                  AuthStatus.locked => RoutePaths.unlock,
                  AuthStatus.loggedOut ||
                  AuthStatus.otpSent ||
                  AuthStatus.needsSecuritySetup => RoutePaths.login,
                };
                context.go(nextRoute);
              }
            },
            builder: (context, value, child) {
              return Opacity(
                opacity: value,
                child: Transform.scale(
                  scale: 0.88 + (0.12 * value),
                  child: child,
                ),
              );
            },
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(24),
                  child: Image.asset(
                    'assets/images/app_logo.png',
                    width: 96,
                    height: 96,
                    errorBuilder: (_, _, _) => Container(
                      width: 96,
                      height: 96,
                      decoration: BoxDecoration(
                        color: AppColors.accentBlue.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: const Icon(
                        Icons.candlestick_chart_rounded,
                        size: 48,
                        color: AppColors.profitGreenDark,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  AppConstants.appName,
                  style: AppTextStyles.headlineLarge.copyWith(
                    color: Colors.white,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Real-Time Indian Equity Trading',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
