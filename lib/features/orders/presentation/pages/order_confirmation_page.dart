import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:trading_app_021/app/router/route_names.dart';
import 'package:trading_app_021/app/theme/app_colors.dart';
import 'package:trading_app_021/app/theme/app_dimensions.dart';
import 'package:trading_app_021/app/theme/app_text_styles.dart';
import 'package:trading_app_021/core/utils/currency_formatter.dart';
import 'package:trading_app_021/core/utils/date_formatter.dart';
import 'package:trading_app_021/core/widgets/app_error_widget.dart';
import 'package:trading_app_021/features/orders/domain/entities/trade_order.dart';
import 'package:trading_app_021/features/orders/presentation/cubit/order_history_cubit.dart';
import 'package:trading_app_021/features/orders/presentation/cubit/order_history_state.dart';

/// Displays full execution details after a successful Buy or Sell order.
class OrderConfirmationPage extends StatelessWidget {
  const OrderConfirmationPage({
    super.key,
    required this.orderId,
    this.initialOrder,
  });

  final String orderId;
  final TradeOrder? initialOrder;

  @override
  Widget build(BuildContext context) {
    if (initialOrder != null) {
      return _ConfirmationScaffold(order: initialOrder!);
    }

    return BlocSelector<OrderHistoryCubit, OrderHistoryState, TradeOrder?>(
      selector: (state) =>
          state.orders.where((o) => o.id == orderId).firstOrNull,
      builder: (context, order) {
        if (order == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Order Confirmation')),
            body: AppErrorWidget(message: 'Order $orderId not found.'),
          );
        }
        return _ConfirmationScaffold(order: order);
      },
    );
  }
}

class _ConfirmationScaffold extends StatelessWidget {
  const _ConfirmationScaffold({required this.order});

  final TradeOrder order;

  @override
  Widget build(BuildContext context) {
    final isBuy = order.side == OrderSide.buy;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final badgeColor = isBuy
        ? (isDark ? AppColors.profitGreenDark : AppColors.profitGreen)
        : (isDark ? AppColors.lossRedDark : AppColors.lossRed);

    return Scaffold(
      appBar: AppBar(title: const Text('Order Executed')),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppDimensions.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 68,
                height: 68,
                decoration: BoxDecoration(
                  color: badgeColor.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.check_circle_rounded,
                  size: 40,
                  color: badgeColor,
                ),
              ),
            ),
            const SizedBox(height: AppDimensions.md),
            Text(
              '${isBuy ? 'Buy' : 'Sell'} Order Confirmed',
              style: AppTextStyles.headlineMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppDimensions.xs),
            Text(
              order.id,
              style: AppTextStyles.bodySmall.copyWith(
                color: theme.textTheme.bodySmall?.color?.withValues(alpha: 0.7),
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppDimensions.xl),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppDimensions.lg),
                child: Column(
                  children: [
                    _DetailRow(label: 'Order ID', value: order.id),
                    const Divider(height: 20),
                    _DetailRow(
                      label: 'Stock',
                      value: '${order.symbol} (${order.companyName})',
                    ),
                    const Divider(height: 20),
                    _DetailRow(
                      label: 'Side',
                      value: isBuy ? 'BUY' : 'SELL',
                      valueColor: badgeColor,
                    ),
                    const Divider(height: 20),
                    _DetailRow(
                      label: 'Quantity',
                      value: '${order.quantity} shares',
                    ),
                    const Divider(height: 20),
                    _DetailRow(
                      label: 'Execution Price',
                      value: CurrencyFormatter.formatInr(
                        order.executionPricePaise,
                      ),
                    ),
                    const Divider(height: 20),
                    const _DetailRow(
                      label: 'Order Type',
                      value: 'NSE • Market (CNC)',
                    ),
                    const Divider(height: 20),
                    const _DetailRow(
                      label: 'Brokerage & Charges',
                      value: '₹0.00',
                    ),
                    const Divider(height: 20),
                    _DetailRow(
                      label: 'Total Order Value',
                      value: CurrencyFormatter.formatInr(order.totalValuePaise),
                      isBold: true,
                    ),
                    const Divider(height: 20),
                    _DetailRow(
                      label: 'Payment Status',
                      value: isBuy
                          ? 'Debited from Wallet'
                          : 'Credited to Wallet',
                      valueColor: badgeColor,
                    ),
                    const Divider(height: 20),
                    _DetailRow(
                      label: 'Execution Time',
                      value: DateFormatter.formatOrderTimestamp(order.timestamp),
                    ),
                    const Divider(height: 20),
                    _DetailRow(
                      label: 'Updated Wallet Balance',
                      value: CurrencyFormatter.formatInr(
                        order.walletBalanceAfterPaise,
                      ),
                      isBold: true,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppDimensions.xl),
            FilledButton(
              onPressed: () => context.go(RoutePaths.portfolio),
              child: const Text('View Portfolio'),
            ),
            const SizedBox(height: AppDimensions.sm),
            OutlinedButton(
              onPressed: () => context.go(RoutePaths.orders),
              child: const Text('View Order History'),
            ),
          ],
        ),
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.label,
    required this.value,
    this.isBold = false,
    this.valueColor,
  });

  final String label;
  final String value;
  final bool isBold;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: Theme.of(context).textTheme.bodyMedium),
        const SizedBox(width: AppDimensions.md),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: AppTextStyles.priceMedium.copyWith(
              fontWeight: isBold ? FontWeight.w700 : FontWeight.w600,
              color: valueColor,
            ),
          ),
        ),
      ],
    );
  }
}
