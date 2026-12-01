import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_dimensions.dart';
import '../../../../core/widgets/app_empty_state.dart';
import '../../../../core/widgets/app_error_widget.dart';
import '../../../../core/widgets/app_loader.dart';
import '../../../orders/presentation/widgets/sell_order_bottom_sheet.dart';
import '../../../wallet/presentation/widgets/wallet_balance_chip.dart';
import '../cubit/holdings_cubit.dart';
import '../cubit/holdings_state.dart';
import '../widgets/holding_tile.dart';
import '../widgets/portfolio_summary_card.dart';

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
              return PopupMenuButton<HoldingSortOption>(
                tooltip: 'Sort holdings',
                icon: const Icon(Icons.sort_rounded),
                initialValue: activeSort,
                onSelected: (option) {
                  context.read<HoldingsCubit>().setSortOption(option);
                },
                itemBuilder: (context) => HoldingSortOption.values
                    .map(
                      (option) => CheckedPopupMenuItem<HoldingSortOption>(
                        value: option,
                        checked: option == activeSort,
                        child: Text(option.label),
                      ),
                    )
                    .toList(growable: false),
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
}
