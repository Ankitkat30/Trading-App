import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:trading_app_021/app/di/injection_container.dart';
import 'package:trading_app_021/app/router/route_names.dart';
import 'package:trading_app_021/app/theme/app_colors.dart';
import 'package:trading_app_021/app/theme/app_dimensions.dart';
import 'package:trading_app_021/app/theme/app_text_styles.dart';
import 'package:trading_app_021/core/constants/stock_constants.dart';
import 'package:trading_app_021/core/utils/app_snackbar.dart';
import 'package:trading_app_021/core/utils/currency_formatter.dart';
import 'package:trading_app_021/core/widgets/app_error_widget.dart';
import 'package:trading_app_021/core/widgets/price_change_text.dart';
import 'package:trading_app_021/core/widgets/price_flash_widget.dart';
import 'package:trading_app_021/features/orders/domain/entities/trade_order.dart';
import 'package:trading_app_021/features/orders/presentation/cubit/order_ticket_cubit.dart';
import 'package:trading_app_021/features/orders/presentation/cubit/order_ticket_state.dart';
import 'package:trading_app_021/shared/widgets/stock_symbol.dart';

/// Trading ticket screen for placing Buy and Sell orders with live LTP.
class OrderTicketPage extends StatelessWidget {
  const OrderTicketPage({
    super.key,
    required this.symbol,
    this.initialSide = OrderSide.buy,
  });

  final String symbol;
  final OrderSide initialSide;

  @override
  Widget build(BuildContext context) {
    final stock = StockConstants.findBySymbol(symbol);
    if (stock == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Order Ticket')),
        body: AppErrorWidget(message: 'Stock "$symbol" was not found.'),
      );
    }

    return BlocProvider<OrderTicketCubit>(
      create: (_) => OrderTicketCubit(
        stock: stock,
        marketRepository: sl(),
        walletRepository: sl(),
        holdingsRepository: sl(),
        executeOrder: sl(),
      )
        ..initialize()
        ..setSide(initialSide),
      child: const _OrderTicketView(),
    );
  }
}

class _OrderTicketView extends StatelessWidget {
  const _OrderTicketView();

  @override
  Widget build(BuildContext context) {
    return BlocListener<OrderTicketCubit, OrderTicketState>(
      listenWhen: (prev, curr) => prev.status != curr.status,
      listener: (context, state) {
        if (state.status == OrderTicketStatus.success &&
            state.executedOrder != null) {
          context.pushReplacement(
            RoutePaths.orderConfirmationFor(state.executedOrder!.id),
            extra: state.executedOrder,
          );
        } else if (state.status == OrderTicketStatus.failure &&
            state.errorMessage != null) {
          AppSnackBar.show(context, state.errorMessage!, isError: true);
        }
      },
      child: Scaffold(
        appBar: AppBar(title: const Text('Place Order')),
        body: SafeArea(
          top: false,
          child: BlocBuilder<OrderTicketCubit, OrderTicketState>(
          builder: (context, state) {
            final theme = Theme.of(context);
            final isDark = theme.brightness == Brightness.dark;
            final isBuy = state.side == OrderSide.buy;
            final actionColor = isBuy
                ? (isDark ? AppColors.profitGreenDark : AppColors.profitGreen)
                : (isDark ? AppColors.lossRedDark : AppColors.lossRed);

            return SingleChildScrollView(
              padding: const EdgeInsets.all(AppDimensions.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _LivePriceCard(state: state),
                  const SizedBox(height: AppDimensions.lg),
                  SegmentedButton<OrderSide>(
                    segments: const [
                      ButtonSegment(
                        value: OrderSide.buy,
                        label: Text('BUY'),
                        icon: Icon(Icons.add_circle_outline),
                      ),
                      ButtonSegment(
                        value: OrderSide.sell,
                        label: Text('SELL'),
                        icon: Icon(Icons.remove_circle_outline),
                      ),
                    ],
                    selected: {state.side},
                    onSelectionChanged: state.isSubmitting
                        ? null
                        : (selected) {
                            context.read<OrderTicketCubit>().setSide(
                              selected.first,
                            );
                          },
                  ),
                  const SizedBox(height: AppDimensions.lg),
                  TextFormField(
                    key: ValueKey('qty_preset_${state.presetVersion}'),
                    initialValue: state.quantityInput,
                    enabled: !state.isSubmitting,
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[0-9.-]')),
                    ],
                    decoration: InputDecoration(
                      labelText: 'Quantity (Shares)',
                      hintText: 'Enter whole number of shares',
                      errorText: state.quantityError,
                      suffixText: 'QTY',
                    ),
                    onChanged: (value) {
                      context.read<OrderTicketCubit>().updateQuantity(value);
                    },
                  ),
                  const SizedBox(height: AppDimensions.sm),
                  Wrap(
                    spacing: AppDimensions.sm,
                    children: ['1', '5', '10', '25', '50']
                        .map(
                          (preset) => ActionChip(
                            label: Text(preset),
                            visualDensity: VisualDensity.compact,
                            onPressed: state.isSubmitting
                                ? null
                                : () => context
                                      .read<OrderTicketCubit>()
                                      .selectQuantityPreset(preset),
                          ),
                        )
                        .toList(growable: false),
                  ),
                  const SizedBox(height: AppDimensions.lg),
                  _OrderSummaryCard(state: state),
                  if (state.hasInsufficientBalance) ...[
                    const SizedBox(height: AppDimensions.sm),
                    const _WarningBanner(
                      message:
                          'Insufficient wallet balance for this buy order.',
                    ),
                  ],
                  if (state.hasInsufficientHoldings) ...[
                    const SizedBox(height: AppDimensions.sm),
                    _WarningBanner(
                      message: state.heldQuantity == 0
                          ? 'You do not hold any shares of ${state.stock.symbol}.'
                          : 'You only hold ${state.heldQuantity} shares of ${state.stock.symbol}.',
                    ),
                  ],
                  const SizedBox(height: AppDimensions.xl),
                  SizedBox(
                    height: 52,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: actionColor,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(
                            AppDimensions.buttonRadius,
                          ),
                        ),
                      ),
                      onPressed: state.canSubmit
                          ? () => context.read<OrderTicketCubit>().submitOrder()
                          : null,
                      child: state.isSubmitting
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Text(
                              '${isBuy ? 'BUY' : 'SELL'} ${state.stock.symbol}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 16,
                              ),
                            ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    ),
    );
  }
}

class _LivePriceCard extends StatelessWidget {
  const _LivePriceCard({required this.state});

  final OrderTicketState state;

  @override
  Widget build(BuildContext context) {
    final price = state.livePrice;
    final tickKey = price == null || price.sequence == 0
        ? null
        : 'ticket_${state.stock.symbol}_${price.sequence}';

    return Card(
      clipBehavior: Clip.antiAlias,
      child: PriceFlashWidget(
        direction: price?.direction ?? PriceDirection.neutral,
        tickKey: tickKey,
        borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
        child: Padding(
          padding: const EdgeInsets.all(AppDimensions.lg),
          child: Row(
            children: [
              Expanded(
                child: StockSymbolHeader(
                  symbol: state.stock.symbol,
                  companyName: state.stock.companyName,
                  sector: state.stock.sector,
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    CurrencyFormatter.formatInr(state.ltpPaise),
                    style: AppTextStyles.priceLarge,
                  ),
                  const SizedBox(height: 2),
                  PriceChangeText(
                    changePaise: price?.dayChangePaise ?? 0,
                    changeBps: price?.dayChangeBps ?? 0,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OrderSummaryCard extends StatelessWidget {
  const _OrderSummaryCard({required this.state});

  final OrderTicketState state;

  @override
  Widget build(BuildContext context) {
    final isBuy = state.side == OrderSide.buy;
    final qty = state.parsedQuantity ?? 0;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppDimensions.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Payment Breakdown',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppDimensions.md),
            const _SummaryRow(
              label: 'Order Type',
              value: 'NSE • Market (CNC)',
            ),
            const SizedBox(height: AppDimensions.sm),
            _SummaryRow(
              label: 'Price per Share (LTP)',
              value: CurrencyFormatter.formatInr(state.ltpPaise),
            ),
            const SizedBox(height: AppDimensions.sm),
            _SummaryRow(
              label: 'Quantity',
              value: '$qty ${qty == 1 ? 'share' : 'shares'}',
            ),
            const SizedBox(height: AppDimensions.sm),
            const _SummaryRow(
              label: 'Brokerage & Charges',
              value: '₹0.00',
            ),
            const Divider(height: 20),
            _SummaryRow(
              label: isBuy ? 'Total Payable' : 'Net Sale Proceeds',
              value: CurrencyFormatter.formatInr(state.estimatedOrderValuePaise),
              isBold: true,
            ),
            const Divider(height: 20),
            _SummaryRow(
              label: 'Available Wallet Balance',
              value: CurrencyFormatter.formatInr(state.walletBalancePaise),
            ),
            const SizedBox(height: AppDimensions.sm),
            _SummaryRow(
              label: 'Held Quantity (${state.stock.symbol})',
              value: '${state.heldQuantity} shares',
            ),
            const Divider(height: 20),
            _SummaryRow(
              label: 'Balance After Order',
              value: CurrencyFormatter.formatInr(
                state.estimatedRemainingBalancePaise,
              ),
              valueColor: state.estimatedRemainingBalancePaise < 0
                  ? AppColors.lossRed
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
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
        Flexible(
          child: Text(label, style: Theme.of(context).textTheme.bodyMedium),
        ),
        const SizedBox(width: AppDimensions.sm),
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

class _WarningBanner extends StatelessWidget {
  const _WarningBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppDimensions.md),
      decoration: BoxDecoration(
        color: AppColors.lossRed.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(AppDimensions.buttonRadius),
        border: Border.all(color: AppColors.lossRed.withValues(alpha: 0.4)),
      ),
      child: Row(
        children: [
          const Icon(Icons.warning_amber_rounded, color: AppColors.lossRed),
          const SizedBox(width: AppDimensions.sm),
          Expanded(
            child: Text(
              message,
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: AppColors.lossRed),
            ),
          ),
        ],
      ),
    );
  }
}
