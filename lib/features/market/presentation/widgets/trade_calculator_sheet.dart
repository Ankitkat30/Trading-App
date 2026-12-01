import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:trading_app_021/app/theme/app_colors.dart';
import 'package:trading_app_021/app/theme/app_dimensions.dart';
import 'package:trading_app_021/app/theme/app_text_styles.dart';
import 'package:trading_app_021/core/utils/currency_formatter.dart';
import 'package:trading_app_021/core/utils/decimal_utils.dart';

class _CalculatorState extends Equatable {
  const _CalculatorState({
    required this.buyPricePaise,
    required this.targetPriceInput,
    required this.quantityInput,
  });

  final int buyPricePaise;
  final String targetPriceInput;
  final String quantityInput;

  int get quantity => int.tryParse(quantityInput.trim()) ?? 0;

  int get targetPricePaise {
    final cleaned = targetPriceInput.trim();
    if (cleaned.isEmpty) return 0;
    final parts = cleaned.split('.');
    final rupees = int.tryParse(parts[0]) ?? 0;
    var paisePart = 0;
    if (parts.length > 1) {
      final frac = parts[1].padRight(2, '0').substring(0, 2);
      paisePart = int.tryParse(frac) ?? 0;
    }
    return (rupees * 100) + paisePart;
  }

  int get investedPaise => DecimalUtils.calculateOrderValuePaise(
    pricePaise: buyPricePaise,
    quantity: quantity,
  );

  int get targetValuePaise => DecimalUtils.calculateOrderValuePaise(
    pricePaise: targetPricePaise,
    quantity: quantity,
  );

  int get projectedPnlPaise => targetValuePaise - investedPaise;

  int get roiBps => DecimalUtils.calculatePercentageBps(
    numeratorPaise: projectedPnlPaise,
    denominatorPaise: investedPaise,
  );

  _CalculatorState copyWith({
    String? targetPriceInput,
    String? quantityInput,
  }) {
    return _CalculatorState(
      buyPricePaise: buyPricePaise,
      targetPriceInput: targetPriceInput ?? this.targetPriceInput,
      quantityInput: quantityInput ?? this.quantityInput,
    );
  }

  @override
  List<Object?> get props => [buyPricePaise, targetPriceInput, quantityInput];
}

class _CalculatorCubit extends Cubit<_CalculatorState> {
  _CalculatorCubit({required int buyPricePaise})
    : super(
        _CalculatorState(
          buyPricePaise: buyPricePaise,
          targetPriceInput:
              ((buyPricePaise * 105) ~/ 10000).toString(), // +5% default
          quantityInput: '10',
        ),
      );

  void updateQuantity(String val) => emit(state.copyWith(quantityInput: val));
  void updateTarget(String val) => emit(state.copyWith(targetPriceInput: val));
}

/// Upstox-style Trade Profit & ROI Calculator bottom sheet.
class TradeCalculatorSheet extends StatelessWidget {
  const TradeCalculatorSheet({
    super.key,
    required this.symbol,
    required this.ltpPaise,
  });

  final String symbol;
  final int ltpPaise;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<_CalculatorCubit>(
      create: (_) => _CalculatorCubit(buyPricePaise: ltpPaise),
      child: _CalculatorBody(symbol: symbol),
    );
  }
}

class _CalculatorBody extends StatelessWidget {
  const _CalculatorBody({required this.symbol});

  final String symbol;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final viewInsets = MediaQuery.viewInsetsOf(context).bottom;

    return SafeArea(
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
          child: BlocBuilder<_CalculatorCubit, _CalculatorState>(
            builder: (context, state) {
              final isProfit = state.projectedPnlPaise >= 0;
              final pnlColor = isProfit
                  ? (isDark ? AppColors.profitGreenDark : AppColors.profitGreen)
                  : (isDark ? AppColors.lossRedDark : AppColors.lossRed);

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
                  Text(
                    '$symbol Profit Calculator',
                    style: theme.textTheme.titleLarge,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Current Buy Price: ${CurrencyFormatter.formatInr(state.buyPricePaise)}',
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(height: AppDimensions.lg),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          initialValue: state.quantityInput,
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          decoration: const InputDecoration(
                            labelText: 'Quantity',
                            suffixText: 'QTY',
                          ),
                          onChanged: (v) => context
                              .read<_CalculatorCubit>()
                              .updateQuantity(v),
                        ),
                      ),
                      const SizedBox(width: AppDimensions.md),
                      Expanded(
                        child: TextFormField(
                          initialValue: state.targetPriceInput,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          inputFormatters: [
                            FilteringTextInputFormatter.allow(
                              RegExp(r'^\d*\.?\d{0,2}'),
                            ),
                          ],
                          decoration: const InputDecoration(
                            labelText: 'Target Price',
                            prefixText: '₹ ',
                          ),
                          onChanged: (v) =>
                              context.read<_CalculatorCubit>().updateTarget(v),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppDimensions.lg),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(AppDimensions.lg),
                      child: Column(
                        children: [
                          _CalcRow(
                            label: 'Invested Capital',
                            value: CurrencyFormatter.formatInr(
                              state.investedPaise,
                            ),
                          ),
                          const SizedBox(height: AppDimensions.sm),
                          _CalcRow(
                            label: 'Target Value',
                            value: CurrencyFormatter.formatInr(
                              state.targetValuePaise,
                            ),
                          ),
                          const Divider(height: 20),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Projected P&L',
                                style: theme.textTheme.titleSmall,
                              ),
                              Text(
                                '${CurrencyFormatter.formatInr(state.projectedPnlPaise, showPlusSign: true)} '
                                '(${CurrencyFormatter.formatPercentageBps(state.roiBps)})',
                                style: AppTextStyles.priceMedium.copyWith(
                                  color: pnlColor,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _CalcRow extends StatelessWidget {
  const _CalcRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: Theme.of(context).textTheme.bodyMedium),
        Text(value, style: AppTextStyles.priceMedium),
      ],
    );
  }
}
