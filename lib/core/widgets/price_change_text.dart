import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text_styles.dart';
import '../utils/currency_formatter.dart';

/// Displays absolute change and percentage change with green/red semantics.
class PriceChangeText extends StatelessWidget {
  const PriceChangeText({
    super.key,
    required this.changePaise,
    required this.changeBps,
    this.showIcon = true,
  });

  final int changePaise;
  final int changeBps;
  final bool showIcon;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isPositive = changePaise > 0;
    final isNegative = changePaise < 0;

    final Color color;
    if (isPositive) {
      color = isDark ? AppColors.profitGreenDark : AppColors.profitGreen;
    } else if (isNegative) {
      color = isDark ? AppColors.lossRedDark : AppColors.lossRed;
    } else {
      color = isDark
          ? AppColors.darkTextSecondary
          : AppColors.lightTextSecondary;
    }

    final changeStr = CurrencyFormatter.formatInr(
      changePaise,
      showPlusSign: true,
    );
    final pctStr = CurrencyFormatter.formatPercentageBps(changeBps);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (showIcon && (isPositive || isNegative)) ...[
          Icon(
            isPositive ? Icons.arrow_drop_up : Icons.arrow_drop_down,
            size: 16,
            color: color,
          ),
        ],
        Text(
          '$changeStr ($pctStr)',
          style: AppTextStyles.priceSmall.copyWith(color: color),
        ),
      ],
    );
  }
}
