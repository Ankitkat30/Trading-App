import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:trading_app_021/app/di/injection_container.dart';
import 'package:trading_app_021/app/router/app_router.dart';
import 'package:trading_app_021/app/theme/app_colors.dart';
import 'package:trading_app_021/app/theme/app_theme.dart';
import 'package:trading_app_021/core/constants/app_constants.dart';
import 'package:trading_app_021/features/holdings/presentation/cubit/holdings_cubit.dart';
import 'package:trading_app_021/features/market/presentation/cubit/market_cubit.dart';
import 'package:trading_app_021/features/orders/presentation/cubit/notification_cubit.dart';
import 'package:trading_app_021/features/orders/presentation/cubit/order_history_cubit.dart';
import 'package:trading_app_021/features/orders/presentation/widgets/trade_notification_banner.dart';
import 'package:trading_app_021/features/profile/presentation/cubit/auth_cubit.dart';
import 'package:trading_app_021/features/wallet/presentation/cubit/wallet_cubit.dart';
import 'package:trading_app_021/features/wallet/presentation/cubit/wallet_state.dart';
import 'package:trading_app_021/features/watchlist/presentation/cubit/watchlist_cubit.dart';

class TradingApp extends StatefulWidget {
  const TradingApp({super.key});

  @override
  State<TradingApp> createState() => _TradingAppState();
}

class _TradingAppState extends State<TradingApp> {
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    _router = AppRouter.createRouter();
  }

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<MarketCubit>(
          create: (_) => sl<MarketCubit>()..initialize(),
        ),
        BlocProvider<WatchlistCubit>(
          create: (_) => sl<WatchlistCubit>()..loadWatchlists(),
        ),
        BlocProvider<HoldingsCubit>(
          create: (_) => sl<HoldingsCubit>()..initialize(),
        ),
        BlocProvider<WalletCubit>(
          create: (_) => sl<WalletCubit>()..initialize(),
        ),
        BlocProvider<OrderHistoryCubit>(
          create: (_) => sl<OrderHistoryCubit>()..loadOrders(),
        ),
        BlocProvider<NotificationCubit>(
          create: (_) => sl<NotificationCubit>()..initialize(),
        ),
        BlocProvider<AuthCubit>(
          create: (_) => sl<AuthCubit>()..initialize(),
        ),
      ],
      child: BlocSelector<WalletCubit, WalletState, ThemeMode>(
        selector: (state) => state.themeMode,
        builder: (context, themeMode) {
          final isDark = themeMode == ThemeMode.dark;
          final overlayStyle = SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            statusBarIconBrightness:
                isDark ? Brightness.light : Brightness.dark,
            systemNavigationBarColor: isDark
                ? AppColors.darkScaffold
                : AppColors.lightScaffold,
            systemNavigationBarDividerColor: Colors.transparent,
            systemNavigationBarIconBrightness:
                isDark ? Brightness.light : Brightness.dark,
          );

          return AnnotatedRegion<SystemUiOverlayStyle>(
            value: overlayStyle,
            child: MaterialApp.router(
              title: AppConstants.appName,
              debugShowCheckedModeBanner: false,
              theme: AppTheme.lightTheme,
              darkTheme: AppTheme.darkTheme,
              themeMode: themeMode,
              routerConfig: _router,
              builder: (context, child) {
                return Stack(
                  children: [
                    ?child,
                    const TradeNotificationBanner(),
                  ],
                );
              },
            ),
          );
        },
      ),
    );
  }
}
