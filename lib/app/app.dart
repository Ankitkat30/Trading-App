import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../core/constants/app_constants.dart';
import '../features/holdings/presentation/cubit/holdings_cubit.dart';
import '../features/market/presentation/cubit/market_cubit.dart';
import '../features/orders/presentation/cubit/order_history_cubit.dart';
import '../features/profile/presentation/cubit/auth_cubit.dart';
import '../features/wallet/presentation/cubit/wallet_cubit.dart';
import '../features/wallet/presentation/cubit/wallet_state.dart';
import '../features/watchlist/presentation/cubit/watchlist_cubit.dart';
import 'di/injection_container.dart';
import 'router/app_router.dart';
import 'theme/app_theme.dart';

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
        BlocProvider<AuthCubit>(
          create: (_) => sl<AuthCubit>()..initialize(),
        ),
      ],
      child: BlocSelector<WalletCubit, WalletState, ThemeMode>(
        selector: (state) => state.themeMode,
        builder: (context, themeMode) {
          return MaterialApp.router(
            title: AppConstants.appName,
            debugShowCheckedModeBanner: false,
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: themeMode,
            routerConfig: _router,
          );
        },
      ),
    );
  }
}
