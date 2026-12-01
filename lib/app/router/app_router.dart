import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:trading_app_021/app/router/route_names.dart';
import 'package:trading_app_021/features/holdings/presentation/pages/portfolio_page.dart';
import 'package:trading_app_021/features/market/presentation/pages/market_overview_page.dart';
import 'package:trading_app_021/features/market/presentation/pages/stock_detail_page.dart';
import 'package:trading_app_021/features/orders/domain/entities/trade_order.dart';
import 'package:trading_app_021/features/orders/presentation/pages/notifications_page.dart';
import 'package:trading_app_021/features/orders/presentation/pages/order_confirmation_page.dart';
import 'package:trading_app_021/features/orders/presentation/pages/order_ticket_page.dart';
import 'package:trading_app_021/features/orders/presentation/pages/orders_page.dart';
import 'package:trading_app_021/features/profile/presentation/pages/app_lock_page.dart';
import 'package:trading_app_021/features/profile/presentation/pages/login_page.dart';
import 'package:trading_app_021/features/profile/presentation/pages/profile_page.dart';
import 'package:trading_app_021/features/splash/presentation/pages/splash_page.dart';
import 'package:trading_app_021/features/watchlist/presentation/pages/watchlist_page.dart';
import 'package:trading_app_021/shared/widgets/app_bottom_navigation.dart';

/// Application router using [StatefulShellRoute.indexedStack] so switching tabs
/// preserves scroll position and never restarts market subscriptions.
abstract final class AppRouter {
  static GoRouter createRouter() {
    final rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');

    return GoRouter(
      navigatorKey: rootNavigatorKey,
      initialLocation: RoutePaths.splash,
      routes: [
        GoRoute(
          path: RoutePaths.splash,
          name: RouteNames.splash,
          builder: (context, state) => const SplashPage(),
        ),
        GoRoute(
          path: RoutePaths.login,
          name: RouteNames.login,
          builder: (context, state) => const LoginPage(),
        ),
        GoRoute(
          path: RoutePaths.unlock,
          name: RouteNames.unlock,
          builder: (context, state) => const AppLockPage(),
        ),
        StatefulShellRoute.indexedStack(
          builder: (context, state, navigationShell) {
            return AppBottomNavigationShell(navigationShell: navigationShell);
          },
          branches: [
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: RoutePaths.market,
                  name: RouteNames.market,
                  builder: (context, state) => const MarketOverviewPage(),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: RoutePaths.watchlist,
                  name: RouteNames.watchlist,
                  builder: (context, state) => const WatchlistPage(),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: RoutePaths.portfolio,
                  name: RouteNames.portfolio,
                  builder: (context, state) => const PortfolioPage(),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: RoutePaths.orders,
                  name: RouteNames.orders,
                  builder: (context, state) => const OrdersPage(),
                ),
              ],
            ),
          ],
        ),
        GoRoute(
          parentNavigatorKey: rootNavigatorKey,
          path: RoutePaths.stockDetail,
          name: RouteNames.stockDetail,
          builder: (context, state) {
            final symbol = state.pathParameters['symbol'] ?? '';
            return StockDetailPage(symbol: symbol);
          },
        ),
        GoRoute(
          parentNavigatorKey: rootNavigatorKey,
          path: RoutePaths.orderTicket,
          name: RouteNames.orderTicket,
          builder: (context, state) {
            final symbol = state.pathParameters['symbol'] ?? '';
            final sideParam = state.uri.queryParameters['side'];
            final initialSide = sideParam == 'sell'
                ? OrderSide.sell
                : OrderSide.buy;
            return OrderTicketPage(
              symbol: symbol,
              initialSide: initialSide,
            );
          },
        ),
        GoRoute(
          parentNavigatorKey: rootNavigatorKey,
          path: RoutePaths.orderConfirmation,
          name: RouteNames.orderConfirmation,
          builder: (context, state) {
            final orderId = state.pathParameters['orderId'] ?? '';
            final extra = state.extra;
            return OrderConfirmationPage(
              orderId: orderId,
              initialOrder: extra is TradeOrder ? extra : null,
            );
          },
        ),
        GoRoute(
          parentNavigatorKey: rootNavigatorKey,
          path: RoutePaths.notifications,
          name: RouteNames.notifications,
          builder: (context, state) => const NotificationsPage(),
        ),
        GoRoute(
          parentNavigatorKey: rootNavigatorKey,
          path: RoutePaths.profile,
          name: RouteNames.profile,
          builder: (context, state) => const ProfilePage(),
        ),
      ],
    );
  }
}
