import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:trading_app_021/app/router/route_names.dart';
import 'package:trading_app_021/app/theme/app_dimensions.dart';
import 'package:trading_app_021/core/widgets/app_empty_state.dart';
import 'package:trading_app_021/core/widgets/app_error_widget.dart';
import 'package:trading_app_021/core/widgets/app_loader.dart';
import 'package:trading_app_021/features/holdings/presentation/cubit/holdings_cubit.dart';
import 'package:trading_app_021/features/holdings/presentation/cubit/holdings_state.dart';
import 'package:trading_app_021/features/holdings/presentation/widgets/holding_tile.dart';
import 'package:trading_app_021/features/holdings/presentation/widgets/portfolio_summary_card.dart';
import 'package:trading_app_021/features/orders/presentation/widgets/sell_order_bottom_sheet.dart';
import 'package:trading_app_021/features/wallet/presentation/widgets/wallet_balance_chip.dart';

/// Portfolio / Holdings screen with live aggregate P&L and sorting.
class PortfolioPage extends StatelessWidget {
  const PortfolioPage({super.key});
  

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Portfolio'),
        actions: [
          const WalletBalanceChip(),
          const SizedBox(width: AppDimensions.sm),
          BlocSelector<HoldingsCubit, HoldingsState, HoldingSortOption>(
            selector: (state) => state.sortOption,
            builder: (context, activeSort) {
              return IconButton(
                tooltip: 'Sort holdings',
                icon: const Icon(Icons.tune_rounded),
                onPressed: () => _showSortSheet(context, activeSort),
              );
            },
          ),
        ],
      ),
      body: BlocBuilder<HoldingsCubit, HoldingsState>(
        builder: (context, state) {
          return switch (state.status) {
            HoldingsStatus.initial || HoldingsStatus.loading =>
              const AppLoader(message: 'Loading portfolio...'),
            HoldingsStatus.error => AppErrorWidget(
              message: state.errorMessage ?? 'Unable to load portfolio.',
              onRetry: () => context.read<HoldingsCubit>().initialize(),
            ),
            HoldingsStatus.loaded => state.holdings.isEmpty
                ? AppEmptyState(
                    icon: Icons.pie_chart_outline_rounded,
                    title: 'No Holdings Yet',
                    subtitle:
                        'Buy stocks from Market or Watchlist to build your portfolio.',
                    actionLabel: 'Browse Market',
                    onAction: () => context.go(RoutePaths.market),
                  )
                : Column(
                    children: [
                      PortfolioSummaryCard(summary: state.summary),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppDimensions.lg,
                          vertical: AppDimensions.xs,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Holdings (${state.holdings.length})',
                              style: Theme.of(context).textTheme.titleSmall,
                            ),
                            const SizedBox(width: AppDimensions.sm),
                            Flexible(
                              child: Text(
                                'Sorted by ${state.sortOption.label}',
                                style: Theme.of(context).textTheme.bodySmall,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: ListView.builder(
                          padding: const EdgeInsets.only(
                            bottom: 100,
                          ),
                          itemCount: state.holdings.length,
                          itemBuilder: (context, index) {
                            final holding = state.holdings[index];
                            return HoldingTile(
                              key: ValueKey(holding.symbol),
                              holding: holding,
                              onTap: () => showModalBottomSheet<void>(
                                context: context,
                                useRootNavigator: true,
                                isScrollControlled: true,
                                useSafeArea: true,
                                builder: (_) => SellOrderBottomSheet(
                                  holding: holding,
                                  parentRouterContext: context,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
          };
        },
      ),
    );
  }

  void _showSortSheet(BuildContext context, HoldingSortOption activeSort) {
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      builder: (sheetContext) {
        final theme = Theme.of(sheetContext);
        final bottomPad = MediaQuery.viewPaddingOf(sheetContext).bottom;
        return SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              AppDimensions.lg,
              AppDimensions.sm,
              AppDimensions.lg,
              AppDimensions.lg + bottomPad,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: theme.dividerColor,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: AppDimensions.md),
                Text(
                  'Sort Holdings',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AppDimensions.md),
                for (final option in HoldingSortOption.values) ...[
                  Card(
                    clipBehavior: Clip.antiAlias,
                    color: option == activeSort
                        ? theme.colorScheme.secondary.withValues(alpha: 0.08)
                        : null,
                    child: ListTile(
                      leading: Icon(
                        switch (option) {
                          HoldingSortOption.pnlDescending =>
                            Icons.trending_up_rounded,
                          HoldingSortOption.symbol =>
                            Icons.sort_by_alpha_rounded,
                          HoldingSortOption.marketValueDescending =>
                            Icons.account_balance_wallet_outlined,
                        },
                        color: option == activeSort
                            ? theme.colorScheme.secondary
                            : null,
                      ),
                      title: Text(
                        option.label,
                        style: TextStyle(
                          fontWeight: option == activeSort
                              ? FontWeight.w700
                              : FontWeight.w500,
                        ),
                      ),
                      subtitle: Text(switch (option) {
                        HoldingSortOption.pnlDescending =>
                          'Highest unrealized profit first',
                        HoldingSortOption.symbol =>
                          'Alphabetical order by ticker',
                        HoldingSortOption.marketValueDescending =>
                          'Largest position value first',
                      }),
                      trailing: option == activeSort
                          ? Icon(
                              Icons.check_circle_rounded,
                              color: theme.colorScheme.secondary,
                            )
                          : null,
                      onTap: () {
                        context.read<HoldingsCubit>().setSortOption(option);
                        Navigator.of(sheetContext).pop();
                      },
                    ),
                  ),
                  const SizedBox(height: AppDimensions.xs),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}
