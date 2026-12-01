import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:trading_app_021/app/router/route_names.dart';
import 'package:trading_app_021/app/theme/app_colors.dart';
import 'package:trading_app_021/app/theme/app_dimensions.dart';
import 'package:trading_app_021/app/theme/app_text_styles.dart';
import 'package:trading_app_021/core/utils/currency_formatter.dart';
import 'package:trading_app_021/core/utils/date_formatter.dart';
import 'package:trading_app_021/core/widgets/app_empty_state.dart';
import 'package:trading_app_021/core/widgets/app_error_widget.dart';
import 'package:trading_app_021/core/widgets/app_loader.dart';
import 'package:trading_app_021/features/orders/domain/entities/trade_order.dart';
import 'package:trading_app_021/features/orders/presentation/cubit/order_history_cubit.dart';
import 'package:trading_app_021/features/orders/presentation/cubit/order_history_state.dart';
import 'package:trading_app_021/features/wallet/presentation/widgets/wallet_balance_chip.dart';

/// Executed order history screen.
class OrdersPage extends StatelessWidget {
  const OrdersPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Orders'),
        actions: const [
          WalletBalanceChip(),
          SizedBox(width: AppDimensions.lg),
        ],
      ),
      body: BlocBuilder<OrderHistoryCubit, OrderHistoryState>(
        builder: (context, state) {
          return switch (state.status) {
            OrderHistoryStatus.initial || OrderHistoryStatus.loading =>
              const AppLoader(message: 'Loading order history...'),
            OrderHistoryStatus.error => AppErrorWidget(
              message: state.errorMessage ?? 'Unable to load orders.',
              onRetry: () => context.read<OrderHistoryCubit>().loadOrders(),
            ),
            OrderHistoryStatus.loaded => state.orders.isEmpty
                ? AppEmptyState(
                    icon: Icons.receipt_long_outlined,
                    title: 'No Orders Executed',
                    subtitle:
                        'Place a Buy or Sell order from Market or Watchlist to see it here.',
                    actionLabel: 'Explore Market',
                    onAction: () => context.go(RoutePaths.market),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(
                      AppDimensions.lg,
                      AppDimensions.lg,
                      AppDimensions.lg,
                      100,
                    ),
                    itemCount: state.orders.length,
                    itemBuilder: (context, index) {
                      final order = state.orders[index];
                      return _OrderTile(
                        key: ValueKey(order.id),
                        order: order,
                        onTap: () => context.push(
                          RoutePaths.orderConfirmationFor(order.id),
                          extra: order,
                        ),
                      );
                    },
                  ),
          };
        },
      ),
    );
  }
}

class _OrderTile extends StatelessWidget {
  const _OrderTile({
    super.key,
    required this.order,
    required this.onTap,
  });

  final TradeOrder order;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isBuy = order.side == OrderSide.buy;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final sideColor = isBuy
        ? (isDark ? AppColors.profitGreenDark : AppColors.profitGreen)
        : (isDark ? AppColors.lossRedDark : AppColors.lossRed);

    return Padding(
      padding: const EdgeInsets.only(bottom: AppDimensions.sm),
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(AppDimensions.lg),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: sideColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    isBuy ? 'BUY' : 'SELL',
                    style: AppTextStyles.labelBadge.copyWith(color: sideColor),
                  ),
                ),
                const SizedBox(width: AppDimensions.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${order.symbol} • ${order.quantity} qty',
                        style: AppTextStyles.titleMedium,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${order.id} • ${DateFormatter.formatOrderTimestamp(order.timestamp)}',
                        style: AppTextStyles.bodySmall.copyWith(
                          color: Theme.of(context).textTheme.bodySmall?.color
                              ?.withValues(alpha: 0.65),
                        ),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      CurrencyFormatter.formatInr(order.totalValuePaise),
                      style: AppTextStyles.priceMedium,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '@ ${CurrencyFormatter.formatInr(order.executionPricePaise)}',
                      style: AppTextStyles.priceSmall.copyWith(
                        color: Theme.of(context).textTheme.bodySmall?.color
                            ?.withValues(alpha: 0.7),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
