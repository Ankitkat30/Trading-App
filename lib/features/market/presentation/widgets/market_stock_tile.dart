import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_dimensions.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../core/constants/stock_constants.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/widgets/price_change_text.dart';
import '../../../../core/widgets/price_flash_widget.dart';
import '../../../../shared/widgets/stock_symbol.dart';
import '../../domain/entities/stock_price.dart';
import '../cubit/market_cubit.dart';
import '../cubit/market_state.dart';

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
                    const SizedBox(width: AppDimensions.md),
                    PriceFlashWidget(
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
                            Text(
                              CurrencyFormatter.formatInr(ltpPaise),
                              style: AppTextStyles.priceMedium,
                            ),
                            const SizedBox(height: 2),
                            PriceChangeText(
                              changePaise: changePaise,
                              changeBps: changeBps,
                            ),
                          ],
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
