import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:trading_app_021/app/theme/app_colors.dart';
import 'package:trading_app_021/app/theme/app_dimensions.dart';
import 'package:trading_app_021/app/theme/app_text_styles.dart';
import 'package:trading_app_021/core/utils/currency_formatter.dart';
import 'package:trading_app_021/features/orders/domain/entities/trade_order.dart';
import 'package:trading_app_021/features/orders/presentation/cubit/notification_cubit.dart';
import 'package:trading_app_021/features/orders/presentation/cubit/notification_state.dart';

/// Top slide-down banner displayed whenever a Buy or Sell order executes.
class TradeNotificationBanner extends StatelessWidget {
  const TradeNotificationBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocSelector<NotificationCubit, NotificationState, TradeNotification?>(
      selector: (state) => state.activeBanner,
      builder: (context, banner) {
        final isVisible = banner != null;
        return IgnorePointer(
          ignoring: !isVisible,
          child: SafeArea(
            child: Align(
              alignment: Alignment.topCenter,
              child: AnimatedSlide(
                offset: isVisible ? Offset.zero : const Offset(0, -1.4),
                duration: const Duration(milliseconds: 280),
                curve: Curves.easeOutCubic,
                child: AnimatedOpacity(
                  opacity: isVisible ? 1.0 : 0.0,
                  duration: const Duration(milliseconds: 220),
                  child: banner == null
                      ? const SizedBox.shrink()
                      : _BannerCard(notification: banner),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _BannerCard extends StatelessWidget {
  const _BannerCard({required this.notification});

  final TradeNotification notification;

  @override
  Widget build(BuildContext context) {
    final order = notification.order;
    final isBuy = order.side == OrderSide.buy;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final accentColor = isBuy
        ? (isDark ? AppColors.profitGreenDark : AppColors.profitGreen)
        : (isDark ? AppColors.lossRedDark : AppColors.lossRed);

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppDimensions.lg,
        AppDimensions.sm,
        AppDimensions.lg,
        0,
      ),
      child: Dismissible(
        key: ValueKey(notification.id),
        direction: DismissDirection.horizontal,
        onDismissed: (_) =>
            context.read<NotificationCubit>().dismissBanner(),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () => context.read<NotificationCubit>().dismissBanner(),
            borderRadius: BorderRadius.circular(16),
            child: Container(
              padding: const EdgeInsets.all(AppDimensions.md),
              decoration: BoxDecoration(
                color: isDark ? AppColors.darkSurface : AppColors.primaryNavy,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: accentColor.withValues(alpha: 0.45)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.25),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: accentColor.withValues(alpha: 0.18),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.check_circle_rounded,
                      color: accentColor,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: AppDimensions.md),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${isBuy ? 'Buy' : 'Sell'} Order Executed • ${order.symbol}',
                          style: AppTextStyles.titleMedium.copyWith(
                            color: Colors.white,
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${order.quantity} qty @ ${CurrencyFormatter.formatInr(order.executionPricePaise)} • ${CurrencyFormatter.formatInr(order.totalValuePaise)}',
                          style: AppTextStyles.priceSmall.copyWith(
                            color: Colors.white70,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.close_rounded,
                    color: Colors.white54,
                    size: 18,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
