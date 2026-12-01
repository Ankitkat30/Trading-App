import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:trading_app_021/app/di/injection_container.dart';
import 'package:trading_app_021/app/router/route_names.dart';
import 'package:trading_app_021/app/theme/app_colors.dart';
import 'package:trading_app_021/app/theme/app_dimensions.dart';
import 'package:trading_app_021/app/theme/app_text_styles.dart';
import 'package:trading_app_021/core/constants/stock_constants.dart';
import 'package:trading_app_021/core/utils/currency_formatter.dart';
import 'package:trading_app_021/core/utils/decimal_utils.dart';
import 'package:trading_app_021/core/widgets/app_error_widget.dart';
import 'package:trading_app_021/core/widgets/price_change_text.dart';
import 'package:trading_app_021/core/widgets/price_flash_widget.dart';
import 'package:trading_app_021/features/holdings/domain/entities/holding.dart';
import 'package:trading_app_021/features/holdings/presentation/cubit/holdings_cubit.dart';
import 'package:trading_app_021/features/holdings/presentation/cubit/holdings_state.dart';
import 'package:trading_app_021/features/market/presentation/cubit/market_cubit.dart';
import 'package:trading_app_021/features/market/presentation/cubit/market_state.dart';
import 'package:trading_app_021/features/market/presentation/cubit/stock_detail_cubit.dart';
import 'package:trading_app_021/features/market/presentation/widgets/stock_price_chart.dart';
import 'package:trading_app_021/features/market/presentation/widgets/trade_calculator_sheet.dart';
import 'package:trading_app_021/shared/widgets/stock_symbol.dart';

/// Upstox-style Stock Detail screen with live price chart, stats, position, and Buy/Sell actions.
class StockDetailPage extends StatelessWidget {
  const StockDetailPage({super.key, required this.symbol});

  final String symbol;

  @override
  Widget build(BuildContext context) {
    final stock = StockConstants.findBySymbol(symbol);
    if (stock == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Stock Details')),
        body: AppErrorWidget(message: 'Stock "$symbol" was not found.'),
      );
    }

    return BlocProvider<StockDetailCubit>(
      create: (_) =>
          StockDetailCubit(stock: stock, marketRepository: sl())..initialize(),
      child: _StockDetailView(stock: stock),
    );
  }
}

class _StockDetailView extends StatelessWidget {
  const _StockDetailView({required this.stock});

  final Stock stock;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final buyColor = isDark ? AppColors.profitGreenDark : AppColors.profitGreen;
    final sellColor = isDark ? AppColors.lossRedDark : AppColors.lossRed;

    return Scaffold(
      appBar: AppBar(
        title: Text(stock.symbol),
        actions: [
          IconButton(
            tooltip: 'Profit Calculator',
            icon: const Icon(Icons.calculate_outlined),
            onPressed: () {
              final ltp = context.read<StockDetailCubit>().state.livePrice.ltpPaise;
              showModalBottomSheet<void>(
                context: context,
                useRootNavigator: true,
                isScrollControlled: true,
                useSafeArea: true,
                builder: (_) => TradeCalculatorSheet(
                  symbol: stock.symbol,
                  ltpPaise: ltp,
                ),
              );
            },
          ),
          BlocSelector<MarketCubit, MarketState, String>(
            selector: (state) => state.selectedExchange.label,
            builder: (context, exchange) {
              return Padding(
                padding: const EdgeInsets.only(right: AppDimensions.lg),
                child: Chip(
                  label: Text(exchange),
                  visualDensity: VisualDensity.compact,
                  labelStyle: AppTextStyles.labelBadge,
                ),
              );
            },
          ),
        ],
      ),
      body: BlocBuilder<StockDetailCubit, StockDetailState>(
        builder: (context, state) {
          final price = state.livePrice;
          final series = StockPriceChart.buildSeries(
            symbol: stock.symbol,
            openPricePaise: price.openPricePaise,
            currentLtpPaise: price.ltpPaise,
            timeframe: state.timeframe,
            liveIntradayPoints: state.intradayPoints,
          );
          final displayedPaise =
              state.scrubIndex != null && state.scrubIndex! < series.length
              ? series[state.scrubIndex!]
              : price.ltpPaise;
          final periodStart = series.first;
          final periodChange = displayedPaise - periodStart;
          final periodBps = DecimalUtils.calculatePercentageBps(
            numeratorPaise: periodChange,
            denominatorPaise: periodStart,
          );
          final highPaise = series.reduce(max);
          final lowPaise = series.reduce(min);
          final tickKey = price.sequence == 0
              ? null
              : 'detail_${stock.symbol}_${price.sequence}';

          return SingleChildScrollView(
            padding: const EdgeInsets.all(AppDimensions.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                StockSymbolHeader(
                  symbol: stock.symbol,
                  companyName: stock.companyName,
                  sector: stock.sector,
                ),
                const SizedBox(height: AppDimensions.md),
                PriceFlashWidget(
                  direction: price.direction,
                  tickKey: tickKey,
                  borderRadius: BorderRadius.circular(10),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 4,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          CurrencyFormatter.formatInr(displayedPaise),
                          style: AppTextStyles.headlineLarge.copyWith(
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                            fontFeatures: AppTextStyles.tabularFigures,
                          ),
                        ),
                        const SizedBox(height: 4),
                        PriceChangeText(
                          changePaise: periodChange,
                          changeBps: periodBps,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppDimensions.md),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppDimensions.md),
                    child: Column(
                      children: [
                        StockPriceChart(
                          pointsPaise: series,
                          isPositive: periodChange >= 0,
                          scrubIndex: state.scrubIndex,
                          onScrubIndexChanged: (idx) => context
                              .read<StockDetailCubit>()
                              .setScrubIndex(idx),
                        ),
                        const SizedBox(height: AppDimensions.md),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: ChartTimeframe.values
                              .map(
                                (tf) => ChoiceChip(
                                  label: Text(tf.label),
                                  selected: state.timeframe == tf,
                                  visualDensity: VisualDensity.compact,
                                  onSelected: (_) => context
                                      .read<StockDetailCubit>()
                                      .setTimeframe(tf),
                                ),
                              )
                              .toList(growable: false),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppDimensions.lg),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppDimensions.lg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Market Stats',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: AppDimensions.md),
                        Row(
                          children: [
                            Expanded(
                              child: _StatItem(
                                label: 'Open',
                                value: CurrencyFormatter.formatInr(
                                  price.openPricePaise,
                                ),
                              ),
                            ),
                            Expanded(
                              child: _StatItem(
                                label: 'Prev. Close',
                                value: CurrencyFormatter.formatInr(
                                  price.previousLtpPaise,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppDimensions.md),
                        Row(
                          children: [
                            Expanded(
                              child: _StatItem(
                                label: '${state.timeframe.label} High',
                                value: CurrencyFormatter.formatInr(highPaise),
                              ),
                            ),
                            Expanded(
                              child: _StatItem(
                                label: '${state.timeframe.label} Low',
                                value: CurrencyFormatter.formatInr(lowPaise),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppDimensions.md),
                BlocSelector<HoldingsCubit, HoldingsState, Holding?>(
                  selector: (hState) => hState.holdings
                      .where((h) => h.symbol == stock.symbol)
                      .firstOrNull,
                  builder: (context, holding) {
                    if (holding == null) return const SizedBox.shrink();
                    final pnl = holding.unrealizedPnlPaise(price.ltpPaise);
                    return Card(
                      child: ListTile(
                        leading: const Icon(Icons.pie_chart_outline_rounded),
                        title: Text(
                          'Your Position: ${holding.quantity} shares',
                          style: AppTextStyles.titleMedium,
                        ),
                        subtitle: Text(
                          'Avg ${CurrencyFormatter.formatInr(holding.averagePricePaise)}',
                        ),
                        trailing: Text(
                          CurrencyFormatter.formatInr(pnl, showPlusSign: true),
                          style: AppTextStyles.priceMedium.copyWith(
                            color: pnl >= 0 ? buyColor : sellColor,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          );
        },
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          padding: const EdgeInsets.fromLTRB(
            AppDimensions.lg,
            AppDimensions.md,
            AppDimensions.lg,
            AppDimensions.md,
          ),
          decoration: BoxDecoration(
            color: theme.scaffoldBackgroundColor,
            border: Border(top: BorderSide(color: theme.dividerColor)),
          ),
          child: Row(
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
                    onPressed: () => context.push(
                      RoutePaths.orderTicketFor(stock.symbol, side: 'buy'),
                    ),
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
                    onPressed: () => context.push(
                      RoutePaths.orderTicketFor(stock.symbol, side: 'sell'),
                    ),
                    child: const Text(
                      'SELL',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  const _StatItem({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: Theme.of(
              context,
            ).textTheme.bodySmall?.color?.withValues(alpha: 0.65),
          ),
        ),
        const SizedBox(height: 2),
        Text(value, style: AppTextStyles.priceMedium),
      ],
    );
  }
}
