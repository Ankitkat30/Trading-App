import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trading_app_021/app/theme/app_dimensions.dart';
import 'package:trading_app_021/app/theme/app_text_styles.dart';
import 'package:trading_app_021/core/constants/stock_constants.dart';
import 'package:trading_app_021/core/utils/currency_formatter.dart';
import 'package:trading_app_021/core/utils/date_formatter.dart';
import 'package:trading_app_021/core/widgets/price_change_text.dart';
import 'package:trading_app_021/core/widgets/price_flash_widget.dart';
import 'package:trading_app_021/features/market/domain/entities/stock_price.dart';
import 'package:trading_app_021/features/market/presentation/cubit/market_cubit.dart';
import 'package:trading_app_021/features/market/presentation/cubit/market_state.dart';
import 'package:trading_app_021/shared/widgets/stock_symbol.dart';

/// Individual stock row that selectively subscribes only to its own [StockPrice].
class MarketStockTile extends StatelessWidget {
  const MarketStockTile({
    super.key,
    required this.stock,
    required this.onTap,
  });

  final Stock stock;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return BlocSelector<MarketCubit, MarketState, StockPrice?>(
      selector: (state) => state.prices[stock.symbol],
      builder: (context, price) {
        final ltpPaise = price?.ltpPaise ?? stock.initialPricePaise;
        final changePaise = price?.dayChangePaise ?? 0;
        final changeBps = price?.dayChangeBps ?? 0;
        final direction = price?.direction ?? PriceDirection.neutral;
        final tickKey = price == null || price.sequence == 0
            ? null
            : '${stock.symbol}_${price.sequence}';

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
                padding: const EdgeInsets.symmetric(
                  horizontal: AppDimensions.lg,
                  vertical: AppDimensions.md,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          StockSymbolHeader(
                            symbol: stock.symbol,
                            companyName: stock.companyName,
                            sector: stock.sector,
                          ),
                          if (price != null) ...[
                            const SizedBox(height: 4),
                            Text(
                              'Updated ${DateFormatter.formatTickTime(price.timestamp)}',
                              style: AppTextStyles.bodySmall.copyWith(
                                fontSize: 10,
                                color: theme.textTheme.bodySmall?.color
                                    ?.withValues(alpha: 0.55),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: AppDimensions.sm),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 145),
                      child: PriceFlashWidget(
                        direction: direction,
                        tickKey: tickKey,
                        borderRadius: BorderRadius.circular(6),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerRight,
                                child: Text(
                                  CurrencyFormatter.formatInr(ltpPaise),
                                  style: AppTextStyles.priceMedium,
                                ),
                              ),
                              const SizedBox(height: 2),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerRight,
                                child: PriceChangeText(
                                  changePaise: changePaise,
                                  changeBps: changeBps,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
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
