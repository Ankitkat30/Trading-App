import 'package:flutter/material.dart';

import 'package:trading_app_021/app/theme/app_dimensions.dart';
import 'package:trading_app_021/app/theme/app_text_styles.dart';
import 'package:trading_app_021/core/constants/stock_constants.dart';
import 'package:trading_app_021/core/utils/currency_formatter.dart';
import 'package:trading_app_021/shared/widgets/stock_symbol.dart';

/// Modern modal bottom sheet with SafeArea allowing the user to pick from the 10 master stocks.
class StockPickerSheet extends StatelessWidget {
  const StockPickerSheet({
    super.key,
    required this.existingSymbols,
    required this.onSelectSymbol,
  });

  final Set<String> existingSymbols;
  final ValueChanged<String> onSelectSymbol;

  @override
  Widget build(BuildContext context) {
    const stocks = StockConstants.masterStocks;
    final theme = Theme.of(context);
    final bottomPadding = MediaQuery.viewPaddingOf(context).bottom;

    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.78,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: AppDimensions.sm),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: theme.dividerColor,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppDimensions.lg,
                AppDimensions.md,
                AppDimensions.sm,
                AppDimensions.sm,
              ),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.secondary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      Icons.candlestick_chart_rounded,
                      size: 20,
                      color: theme.colorScheme.secondary,
                    ),
                  ),
                  const SizedBox(width: AppDimensions.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Add Stocks to Watchlist',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          'Select from ${stocks.length} NSE instruments',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.textTheme.bodySmall?.color?.withValues(
                              alpha: 0.65,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            const Divider(),
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                padding: EdgeInsets.fromLTRB(
                  AppDimensions.lg,
                  AppDimensions.sm,
                  AppDimensions.lg,
                  AppDimensions.lg + bottomPadding,
                ),
                itemCount: stocks.length,
                separatorBuilder: (_, _) =>
                    const SizedBox(height: AppDimensions.xs),
                itemBuilder: (context, index) {
                  final stock = stocks[index];
                  final isAdded = existingSymbols.contains(stock.symbol);
                  return Card(
                    clipBehavior: Clip.antiAlias,
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: AppDimensions.md,
                        vertical: 4,
                      ),
                      title: StockSymbolHeader(
                        symbol: stock.symbol,
                        companyName: stock.companyName,
                        sector: stock.sector,
                      ),
                      trailing: isAdded
                          ? const Icon(
                              Icons.check_circle_rounded,
                              color: Colors.green,
                            )
                          : Text(
                              CurrencyFormatter.formatInr(
                                stock.initialPricePaise,
                              ),
                              style: AppTextStyles.priceSmall.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                      enabled: !isAdded,
                      onTap: isAdded
                          ? null
                          : () {
                              onSelectSymbol(stock.symbol);
                              Navigator.of(context).pop();
                            },
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
