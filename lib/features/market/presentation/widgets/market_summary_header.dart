import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:trading_app_021/app/theme/app_colors.dart';
import 'package:trading_app_021/app/theme/app_dimensions.dart';
import 'package:trading_app_021/app/theme/app_text_styles.dart';
import 'package:trading_app_021/core/constants/market_constants.dart';
import 'package:trading_app_021/features/market/presentation/cubit/market_cubit.dart';
import 'package:trading_app_021/features/market/presentation/cubit/market_state.dart';

/// Displays market breadth (advancers/decliners), tick rate, and stress-mode toggle.
class MarketSummaryHeader extends StatelessWidget {
  const MarketSummaryHeader({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return BlocSelector<MarketCubit, MarketState, _HeaderData>(
      selector: (state) => _HeaderData(
        advancers: state.advancersCount,
        decliners: state.declinersCount,
        isStressMode: state.isStressMode,
        ticksPerSecond: state.ticksPerSecond,
        selectedExchange: state.selectedExchange,
      ),
      builder: (context, data) {
        return Container(
          margin: const EdgeInsets.fromLTRB(
            AppDimensions.lg,
            AppDimensions.sm,
            AppDimensions.lg,
            AppDimensions.sm,
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: AppDimensions.md,
            vertical: AppDimensions.sm,
          ),
          decoration: BoxDecoration(
            color: theme.cardTheme.color,
            borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
            border: Border.all(
              color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
            ),
          ),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
              Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  color: AppColors.profitGreen,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                'LIVE',
                style: AppTextStyles.labelBadge.copyWith(
                  color: isDark
                      ? AppColors.profitGreenDark
                      : AppColors.profitGreen,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(width: AppDimensions.md),
              _BreadthPill(
                label: 'Up',
                count: data.advancers,
                color: isDark
                    ? AppColors.profitGreenDark
                    : AppColors.profitGreen,
              ),
              const SizedBox(width: AppDimensions.sm),
              _BreadthPill(
                label: 'Down',
                count: data.decliners,
                color: isDark ? AppColors.lossRedDark : AppColors.lossRed,
              ),
              const SizedBox(width: AppDimensions.md),
              Text(
                '${data.ticksPerSecond}/s',
                style: AppTextStyles.priceSmall.copyWith(
                  color: theme.textTheme.bodySmall?.color?.withValues(
                    alpha: 0.75,
                  ),
                ),
              ),
              const SizedBox(width: AppDimensions.sm),
              ActionChip(
                label: Text(data.selectedExchange.label),
                visualDensity: VisualDensity.compact,
                labelStyle: AppTextStyles.labelBadge.copyWith(
                  fontWeight: FontWeight.w700,
                ),
                onPressed: () {
                  final next = data.selectedExchange == Exchange.nse
                      ? Exchange.bse
                      : Exchange.nse;
                  context.read<MarketCubit>().setExchange(next);
                },
              ),
              const SizedBox(width: AppDimensions.xs),
              FilterChip(
                label: const Text('Stress 50+'),
                selected: data.isStressMode,
                onSelected: (value) {
                  context.read<MarketCubit>().toggleStressMode(value);
                },
                visualDensity: VisualDensity.compact,
                labelStyle: AppTextStyles.labelBadge,
              ),
            ],
            ),
          ),
        );
      },
    );
  }
}

class _BreadthPill extends StatelessWidget {
  const _BreadthPill({
    required this.label,
    required this.count,
    required this.color,
  });

  final String label;
  final int count;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        '$label: $count',
        style: AppTextStyles.labelBadge.copyWith(color: color),
      ),
    );
  }
}

class _HeaderData {
  const _HeaderData({
    required this.advancers,
    required this.decliners,
    required this.isStressMode,
    required this.ticksPerSecond,
    required this.selectedExchange,
  });

  final int advancers;
  final int decliners;
  final bool isStressMode;
  final int ticksPerSecond;
  final Exchange selectedExchange;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is _HeaderData &&
          advancers == other.advancers &&
          decliners == other.decliners &&
          isStressMode == other.isStressMode &&
          ticksPerSecond == other.ticksPerSecond &&
          selectedExchange == other.selectedExchange;

  @override
  int get hashCode => Object.hash(
    advancers,
    decliners,
    isStressMode,
    ticksPerSecond,
    selectedExchange,
  );
}
