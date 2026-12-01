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
import 'package:trading_app_021/features/holdings/domain/entities/holding.dart';
import 'package:trading_app_021/features/orders/domain/entities/trade_order.dart';
import 'package:trading_app_021/features/orders/presentation/cubit/order_ticket_cubit.dart';
import 'package:trading_app_021/features/orders/presentation/cubit/order_ticket_state.dart';
import 'package:trading_app_021/shared/widgets/stock_symbol.dart';

/// Upstox-style modal bottom sheet for selling a held stock directly from Portfolio.
class SellOrderBottomSheet extends StatelessWidget {
  const SellOrderBottomSheet({
    super.key,
    required this.holding,
    required this.parentRouterContext,
  });

  final Holding holding;
  final BuildContext parentRouterContext;

  @override
  Widget build(BuildContext context) {
    final stock =
        StockConstants.findBySymbol(holding.symbol) ??
        Stock(
          id: 'STK_${holding.symbol}',
          symbol: holding.symbol,
          companyName: holding.companyName,
          initialPricePaise: holding.averagePricePaise,
          sector: 'Equity',
        );

    return BlocProvider<OrderTicketCubit>(
      create: (_) => OrderTicketCubit(
        stock: stock,
        marketRepository: sl(),
        walletRepository: sl(),
        holdingsRepository: sl(),
        executeOrder: sl(),
      )
        ..initialize()
        ..setSide(OrderSide.sell),
      child: _SellBottomSheetBody(
        holding: holding,
        parentRouterContext: parentRouterContext,
      ),
    );
  }
}

class _SellBottomSheetBody extends StatelessWidget {
  const _SellBottomSheetBody({
    required this.holding,
    required this.parentRouterContext,
  });

  final Holding holding;
  final BuildContext parentRouterContext;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final sellColor = isDark ? AppColors.lossRedDark : AppColors.lossRed;
    final viewInsets = MediaQuery.viewInsetsOf(context).bottom;

    return BlocListener<OrderTicketCubit, OrderTicketState>(
      listenWhen: (prev, curr) => prev.status != curr.status,
      listener: (context, state) {
        if (state.status == OrderTicketStatus.success &&
            state.executedOrder != null) {
          final order = state.executedOrder!;
          final router = GoRouter.of(parentRouterContext);
          Navigator.of(context, rootNavigator: true).pop();
          WidgetsBinding.instance.addPostFrameCallback((_) {
            router.push(
              RoutePaths.orderConfirmationFor(order.id),
              extra: order,
            );
          });
        } else if (state.status == OrderTicketStatus.failure &&
            state.errorMessage != null) {
          AppSnackBar.show(context, state.errorMessage!, isError: true);
        }
      },
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.only(bottom: viewInsets),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              AppDimensions.lg,
              AppDimensions.sm,
              AppDimensions.lg,
              AppDimensions.lg,
            ),
            child: BlocBuilder<OrderTicketCubit, OrderTicketState>(
              builder: (context, state) {
                final heldQty = state.heldQuantity > 0
                    ? state.heldQuantity
                    : holding.quantity;
                return Column(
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
                    Row(
                      children: [
                        Expanded(
                          child: StockSymbolHeader(
                            symbol: state.stock.symbol,
                            companyName: state.stock.companyName,
                          ),
                        ),
                        const SizedBox(width: AppDimensions.sm),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              CurrencyFormatter.formatInr(state.ltpPaise),
                              style: AppTextStyles.priceMedium,
                            ),
                            Text(
                              'Held: $heldQty shares',
                              style: AppTextStyles.bodySmall.copyWith(
                                color: theme.textTheme.bodySmall?.color
                                    ?.withValues(alpha: 0.7),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const Divider(height: 24),
                    TextFormField(
                      key: ValueKey('sell_qty_${state.presetVersion}'),
                      initialValue: state.quantityInput,
                      enabled: !state.isSubmitting,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(RegExp(r'[0-9.-]')),
                      ],
                      decoration: InputDecoration(
                        labelText: 'Sell Quantity (Max $heldQty)',
                        hintText: 'Enter shares to sell',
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
                      children: [
                        for (final pct in [25, 50, 75, 100])
                          ActionChip(
                            label: Text(pct == 100 ? 'MAX' : '$pct%'),
                            visualDensity: VisualDensity.compact,
                            onPressed: state.isSubmitting
                                ? null
                                : () {
                                    final qty = ((heldQty * pct) / 100)
                                        .ceil()
                                        .clamp(1, heldQty);
                                    context
                                        .read<OrderTicketCubit>()
                                        .selectQuantityPreset('$qty');
                                  },
                          ),
                      ],
                    ),
                    const SizedBox(height: AppDimensions.md),
                    Container(
                      padding: const EdgeInsets.all(AppDimensions.md),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: theme.dividerColor),
                      ),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Sell Price (LTP)',
                                style: theme.textTheme.bodySmall,
                              ),
                              Text(
                                CurrencyFormatter.formatInr(state.ltpPaise),
                                style: AppTextStyles.priceSmall,
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Quantity × Price',
                                style: theme.textTheme.bodySmall,
                              ),
                              Text(
                                '${state.parsedQuantity ?? 0} × ${CurrencyFormatter.formatInr(state.ltpPaise)}',
                                style: AppTextStyles.priceSmall,
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Brokerage & Charges',
                                style: theme.textTheme.bodySmall,
                              ),
                              const Text(
                                '₹0.00',
                                style: AppTextStyles.priceSmall,
                              ),
                            ],
                          ),
                          const Divider(height: 16),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Net Sale Proceeds',
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                CurrencyFormatter.formatInr(
                                  state.estimatedOrderValuePaise,
                                ),
                                style: AppTextStyles.priceMedium.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    if (state.hasInsufficientHoldings) ...[
                      const SizedBox(height: AppDimensions.sm),
                      Text(
                        'Cannot sell more than $heldQty held shares.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: sellColor,
                        ),
                      ),
                    ],
                    const SizedBox(height: AppDimensions.lg),
                    SizedBox(
                      height: 50,
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: sellColor,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: state.canSubmit
                            ? () =>
                                  context.read<OrderTicketCubit>().submitOrder()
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
                                'SELL ${state.stock.symbol}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 15,
                                ),
                              ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
