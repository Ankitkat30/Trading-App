import 'package:flutter/material.dart';

import 'package:trading_app_021/app/theme/app_dimensions.dart';
import 'package:trading_app_021/app/theme/app_text_styles.dart';

/// Displays a sleek stock monogram badge alongside its ticker symbol and company name.
class StockSymbolHeader extends StatelessWidget {
  const StockSymbolHeader({
    super.key,
    required this.symbol,
    required this.companyName,
    this.sector,
    this.showAvatar = true,
  });

  final String symbol;
  final String companyName;
  final String? sector;
  final bool showAvatar;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final monogram = symbol.length >= 2 ? symbol.substring(0, 2) : symbol;

    return Row(
      children: [
        if (showAvatar) ...[
          Container(
            width: 38,
            height: 38,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: theme.colorScheme.secondary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              monogram,
              style: AppTextStyles.labelBadge.copyWith(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: theme.colorScheme.secondary,
              ),
            ),
          ),
          const SizedBox(width: AppDimensions.md),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(
                      symbol,
                      style: AppTextStyles.titleMedium.copyWith(
                        fontWeight: FontWeight.w700,
                        color: theme.textTheme.titleMedium?.color,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (sector != null) ...[
                    const SizedBox(width: AppDimensions.sm),
                    Flexible(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.secondary.withValues(
                            alpha: 0.08,
                          ),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          sector!,
                          style: AppTextStyles.labelBadge.copyWith(
                            fontSize: 10,
                            color: theme.colorScheme.secondary,
                          ),
                          overflow: TextOverflow.ellipsis,
                          maxLines: 1,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 2),
              Text(
                companyName,
                style: AppTextStyles.bodySmall.copyWith(
                  color: theme.textTheme.bodySmall?.color?.withValues(
                    alpha: 0.68,
                  ),
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
