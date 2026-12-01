import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trading_app_021/app/theme/app_colors.dart';
import 'package:trading_app_021/app/theme/app_dimensions.dart';
import 'package:trading_app_021/app/theme/app_text_styles.dart';
import 'package:trading_app_021/core/constants/stock_constants.dart';
import 'package:trading_app_021/core/utils/currency_formatter.dart';
import 'package:trading_app_021/core/widgets/price_change_text.dart';
import 'package:trading_app_021/features/holdings/domain/entities/holding.dart';
import 'package:trading_app_021/features/market/domain/entities/stock_price.dart';
import 'package:trading_app_021/features/market/presentation/cubit/market_cubit.dart';
import 'package:trading_app_021/features/market/presentation/cubit/market_state.dart';

/// Individual holding row subscribing selectively to its own symbol's LTP.
class HoldingTile extends StatelessWidget {
  const HoldingTile({
    super.key,
    required this.holding,
    required this.onTap,
  });

  final Holding holding;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final fallbackLtp =
        StockConstants.findBySymbol(holding.symbol)?.initialPricePaise ??
        holding.averagePricePaise;

    return BlocSelector<MarketCubit, MarketState, StockPrice?>(
      selector: (state) => state.prices[holding.symbol],
      builder: (context, price) {
        final ltpPaise = price?.ltpPaise ?? fallbackLtp;
        final currentVal = holding.currentValuePaise(ltpPaise);
        final pnl = holding.unrealizedPnlPaise(ltpPaise);
        final pnlBps = holding.pnlBps(ltpPaise);
        final isProfit = pnl >= 0;
        final pnlColor = isProfit
            ? (isDark ? AppColors.profitGreenDark : AppColors.profitGreen)
            : (isDark ? AppColors.lossRedDark : AppColors.lossRed);

        return Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppDimensions.lg,
            vertical: AppDimensions.xs,
          ),
          child: Card(
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.all(AppDimensions.lg),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                holding.symbol,
                                style: AppTextStyles.titleMedium,
                              ),
                              Text(
                                '${holding.quantity} shares • Avg ${CurrencyFormatter.formatInr(holding.averagePricePaise)}',
                                style: AppTextStyles.bodySmall.copyWith(
                                  color: theme.textTheme.bodySmall?.color
                                      ?.withValues(alpha: 0.7),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: AppDimensions.sm),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 145),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerRight,
                                child: Text(
                                  CurrencyFormatter.formatInr(
                                    pnl,
                                    showPlusSign: true,
                                  ),
                                  style: AppTextStyles.priceMedium.copyWith(
                                    color: pnlColor,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerRight,
                                child: PriceChangeText(
                                  changePaise: pnl,
                                  changeBps: pnlBps,
                                  showIcon: false,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: _HoldingMetric(
                            label: 'Invested',
                            value: CurrencyFormatter.formatInr(
                              holding.investedValuePaise,
                            ),
                            alignment: CrossAxisAlignment.start,
                          ),
                        ),
                        Expanded(
                          child: _HoldingMetric(
                            label: 'Current',
                            value: CurrencyFormatter.formatInr(currentVal),
                            alignment: CrossAxisAlignment.center,
                          ),
                        ),
                        Expanded(
                          child: _HoldingMetric(
                            label: 'LTP',
                            value: CurrencyFormatter.formatInr(ltpPaise),
                            alignment: CrossAxisAlignment.end,
                            isBold: true,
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
      },
    );
  }
}

class _HoldingMetric extends StatelessWidget {
  const _HoldingMetric({
    required this.label,
    required this.value,
    required this.alignment,
    this.isBold = false,
  });

  final String label;
  final String value;
  final CrossAxisAlignment alignment;
  final bool isBold;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: alignment,
      children: [
        Text(
          label,
          style: AppTextStyles.bodySmall.copyWith(
            fontSize: 11,
            color: Theme.of(
              context,
            ).textTheme.bodySmall?.color?.withValues(alpha: 0.6),
          ),
        ),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            style: AppTextStyles.priceSmall.copyWith(
              fontWeight: isBold ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }
}
