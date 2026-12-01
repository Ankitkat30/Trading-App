import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:trading_app_021/app/router/route_names.dart';
import 'package:trading_app_021/app/theme/app_dimensions.dart';
import 'package:trading_app_021/core/constants/stock_constants.dart';
import 'package:trading_app_021/core/widgets/app_empty_state.dart';
import 'package:trading_app_021/core/widgets/app_error_widget.dart';
import 'package:trading_app_021/core/widgets/app_loader.dart';
import 'package:trading_app_021/features/market/presentation/cubit/market_cubit.dart';
import 'package:trading_app_021/features/market/presentation/cubit/market_state.dart';
import 'package:trading_app_021/features/market/presentation/widgets/market_stock_tile.dart';
import 'package:trading_app_021/features/market/presentation/widgets/market_summary_header.dart';
import 'package:trading_app_021/features/orders/presentation/cubit/notification_cubit.dart';
import 'package:trading_app_021/features/orders/presentation/cubit/notification_state.dart';
import 'package:trading_app_021/features/wallet/presentation/cubit/wallet_cubit.dart';
import 'package:trading_app_021/features/wallet/presentation/widgets/wallet_balance_chip.dart';

/// Live Market Overview screen displaying all 10 NSE stocks.
class MarketOverviewPage extends StatelessWidget {
  const MarketOverviewPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Market'),
        actions: [
          const WalletBalanceChip(),
          const SizedBox(width: AppDimensions.sm),
          IconButton(
            tooltip: 'Toggle Theme',
            icon: Icon(
              Theme.of(context).brightness == Brightness.dark
                  ? Icons.light_mode_outlined
                  : Icons.dark_mode_outlined,
            ),
            onPressed: () {
              context.read<WalletCubit>().toggleTheme();
            },
          ),
          BlocSelector<NotificationCubit, NotificationState, int>(
            selector: (state) => state.unreadCount,
            builder: (context, unread) {
              return IconButton(
                tooltip: 'Notifications',
                icon: Badge.count(
                  count: unread,
                  isLabelVisible: unread > 0,
                  child: const Icon(Icons.notifications_outlined),
                ),
                onPressed: () {
                  context.read<NotificationCubit>().markAllRead();
                  context.push(RoutePaths.notifications);
                },
              );
            },
          ),
          IconButton(
            tooltip: 'Account & Settings',
            icon: const Icon(Icons.account_circle_outlined),
            onPressed: () => context.push(RoutePaths.profile),
          ),
        ],
      ),
      body: BlocBuilder<MarketCubit, MarketState>(
        buildWhen: (prev, curr) =>
            prev.status != curr.status || prev.stocks != curr.stocks,
        builder: (context, state) {
          return switch (state.status) {
            MarketStatus.initial || MarketStatus.loading => const AppLoader(
              message: 'Connecting to market feed...',
            ),
            MarketStatus.error => AppErrorWidget(
              message: state.errorMessage ?? 'Unable to load market data.',
              onRetry: () => context.read<MarketCubit>().initialize(),
            ),
            MarketStatus.loaded => _MarketLoadedBody(stocks: state.stocks),
          };
        },
      ),
    );
  }
}

class _MarketLoadedBody extends StatelessWidget {
  const _MarketLoadedBody({required this.stocks});

  final List<Stock> stocks;

  @override
  Widget build(BuildContext context) {
    if (stocks.isEmpty) {
      return const AppEmptyState(
        icon: Icons.candlestick_chart_outlined,
        title: 'No stocks available',
        subtitle: 'Market instruments are currently unavailable.',
      );
    }

    return Column(
      children: [
        const MarketSummaryHeader(),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.only(bottom: 100),
            itemCount: stocks.length,
            itemBuilder: (context, index) {
              final stock = stocks[index];
              return MarketStockTile(
                key: ValueKey(stock.symbol),
                stock: stock,
                onTap: () =>
                    context.push(RoutePaths.stockDetailFor(stock.symbol)),
              );
            },
          ),
        ),
      ],
    );
  }
}
