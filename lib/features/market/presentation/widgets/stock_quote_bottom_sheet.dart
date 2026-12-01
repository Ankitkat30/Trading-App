import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_dimensions.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../core/constants/stock_constants.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/widgets/price_change_text.dart';
import '../../../../core/widgets/price_flash_widget.dart';
import '../../../../shared/widgets/stock_symbol.dart';
import '../../../holdings/presentation/cubit/holdings_cubit.dart';
import '../../../holdings/presentation/cubit/holdings_state.dart';
import '../../domain/entities/stock_price.dart';
import '../cubit/market_cubit.dart';
import '../cubit/market_state.dart';

/// Upstox-style stock quote bottom sheet with live LTP, position summary, and Buy/Sell actions.
class StockQuoteBottomSheet extends StatelessWidget {
  const StockQuoteBottomSheet({
    super.key,
    required this.stock,
    required this.parentRouterContext,
  });

  final Stock stock;
  final BuildContext parentRouterContext;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final buyColor = isDark ? AppColors.profitGreenDark : AppColors.profitGreen;
    final sellColor = isDark ? AppColors.lossRedDark : AppColors.lossRed;

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppDimensions.lg,
          AppDimensions.sm,
          AppDimensions.lg,
          AppDimensions.lg,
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
            Row(
              children: [
                Expanded(
                  child: StockSymbolHeader(
                    symbol: stock.symbol,
                    companyName: stock.companyName,
                    sector: stock.sector,
                  ),
                ),
                BlocSelector<MarketCubit, MarketState, String>(
                  selector: (state) => state.selectedExchange.label,
                  builder: (context, exchangeLabel) {
                    return Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.secondary.withValues(
                          alpha: 0.1,
                        ),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        exchangeLabel,
                        style: AppTextStyles.labelBadge.copyWith(
                          color: theme.colorScheme.secondary,
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
            const SizedBox(height: AppDimensions.lg),
            BlocSelector<MarketCubit, MarketState, StockPrice?>(
              selector: (state) => state.prices[stock.symbol],
              builder: (context, price) {
                final ltpPaise = price?.ltpPaise ?? stock.initialPricePaise;
                final changePaise = price?.dayChangePaise ?? 0;
                final changeBps = price?.dayChangeBps ?? 0;
                final direction = price?.direction ?? PriceDirection.neutral;
                final tickKey = price == null || price.sequence == 0
                    ? null
                    : 'quote_${stock.symbol}_${price.sequence}';

                return Container(
                  padding: const EdgeInsets.all(AppDimensions.md),
                  decoration: BoxDecoration(
                    color: theme.scaffoldBackgroundColor,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: theme.dividerColor),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Last Traded Price',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.textTheme.bodySmall?.color
                                  ?.withValues(alpha: 0.65),
                            ),
                          ),
                          const SizedBox(height: 4),
                          PriceFlashWidget(
                            direction: direction,
                            tickKey: tickKey,
                            borderRadius: BorderRadius.circular(6),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                                vertical: 2,
                              ),
                              child: Text(
                                CurrencyFormatter.formatInr(ltpPaise),
                                style: AppTextStyles.priceLarge,
                              ),
                            ),
                          ),
                        ],
                      ),
                      PriceChangeText(
                        changePaise: changePaise,
                        changeBps: changeBps,
                      ),
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: AppDimensions.md),
            BlocSelector<HoldingsCubit, HoldingsState, int>(
              selector: (state) =>
                  state.holdings
                      .where((h) => h.symbol == stock.symbol)
                      .firstOrNull
                      ?.quantity ??
                  0,
              builder: (context, heldQty) {
                return Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Your Position',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.textTheme.bodySmall?.color?.withValues(
                          alpha: 0.7,
                        ),
                      ),
                    ),
                    Text(
                      heldQty > 0 ? '$heldQty shares held' : 'No open position',
                      style: AppTextStyles.bodySmall.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: AppDimensions.lg),
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 48,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: buyColor,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: () {
                        Navigator.of(context).pop();
                        parentRouterContext.push(
                          RoutePaths.orderTicketFor(stock.symbol, side: 'buy'),
                        );
                      },
                      child: const Text(
                        'BUY',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: AppDimensions.md),
                Expanded(
                  child: SizedBox(
                    height: 48,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: sellColor,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: () {
                        Navigator.of(context).pop();
                        parentRouterContext.push(
                          RoutePaths.orderTicketFor(stock.symbol, side: 'sell'),
                        );
                      },
                      child: const Text(
                        'SELL',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
