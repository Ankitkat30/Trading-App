import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_dimensions.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../core/constants/stock_constants.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/widgets/price_change_text.dart';
import '../../../../core/widgets/price_flash_widget.dart';
import '../../../../shared/widgets/stock_symbol.dart';
import '../../../market/domain/entities/stock_price.dart';
import '../../../market/presentation/cubit/market_cubit.dart';
import '../../../market/presentation/cubit/market_state.dart';

/// Watchlist row bound to a specific [symbol] via [BlocSelector].
///
/// Reordering rows never swaps or misbinds prices because each row selects
/// directly from [MarketState.prices] using its immutable [symbol].
class WatchlistStockTile extends StatelessWidget {
  const WatchlistStockTile({
    super.key,
    required this.symbol,
    required this.index,
    required this.onTap,
    required this.onRemove,
  });

  final String symbol;
  final int index;
  final VoidCallback onTap;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final stock = StockConstants.findBySymbol(symbol);
    if (stock == null) return const SizedBox.shrink();

    return BlocSelector<MarketCubit, MarketState, StockPrice?>(
      selector: (state) => state.prices[symbol],
      builder: (context, price) {
        final ltpPaise = price?.ltpPaise ?? stock.initialPricePaise;
        final changePaise = price?.dayChangePaise ?? 0;
        final changeBps = price?.dayChangeBps ?? 0;
        final direction = price?.direction ?? PriceDirection.neutral;
        final tickKey = price == null || price.sequence == 0
            ? null
            : 'wl_${symbol}_${price.sequence}';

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
                  horizontal: AppDimensions.md,
                  vertical: AppDimensions.md,
                ),
                child: Row(
                  children: [
                    ReorderableDragStartListener(
                      index: index,
                      child: const Padding(
                        padding: EdgeInsets.only(right: AppDimensions.sm),
                        child: Icon(Icons.drag_indicator_rounded, size: 20),
                      ),
                    ),
                    Expanded(
                      child: StockSymbolHeader(
                        symbol: stock.symbol,
                        companyName: stock.companyName,
                      ),
                    ),
                    const SizedBox(width: AppDimensions.sm),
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
                    IconButton(
                      tooltip: 'Remove $symbol',
                      icon: const Icon(Icons.close_rounded, size: 18),
                      onPressed: onRemove,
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
