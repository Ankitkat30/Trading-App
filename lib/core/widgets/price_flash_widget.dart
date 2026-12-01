import 'package:flutter/material.dart';

import 'package:trading_app_021/app/theme/app_colors.dart';
import 'package:trading_app_021/core/constants/market_constants.dart';

/// Direction of the most recent price tick.
enum PriceDirection { up, down, neutral }

/// Highlights its [child] with a brief green or red flash when [tickKey] updates.
///
/// Uses [TweenAnimationBuilder] keyed on [tickKey] so animations run purely
/// declaratively without `setState`.
class PriceFlashWidget extends StatelessWidget {
  const PriceFlashWidget({
    super.key,
    required this.direction,
    required this.tickKey,
    required this.child,
    this.borderRadius = BorderRadius.zero,
  });

  final PriceDirection direction;
  final Object? tickKey;
  final Widget child;
  final BorderRadius borderRadius;

  @override
  Widget build(BuildContext context) {
    if (direction == PriceDirection.neutral || tickKey == null) {
      return child;
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final flashColor = switch (direction) {
      PriceDirection.up =>
        isDark ? AppColors.profitFlashDark : AppColors.profitFlashLight,
      PriceDirection.down =>
        isDark ? AppColors.lossFlashDark : AppColors.lossFlashLight,
      PriceDirection.neutral => Colors.transparent,
    };

    return TweenAnimationBuilder<double>(
      key: ValueKey(tickKey),
      tween: Tween<double>(begin: 1.0, end: 0.0),
      duration: MarketConstants.priceFlashDuration,
      curve: Curves.easeOut,
      builder: (context, opacity, widgetChild) {
        return DecoratedBox(
          decoration: BoxDecoration(
            color: Color.lerp(Colors.transparent, flashColor, opacity),
            borderRadius: borderRadius,
          ),
          child: widgetChild,
        );
      },
      child: child,
    );
  }
}
