/// Centralized route names and paths for go_router.
abstract final class RouteNames {
  static const String splash = 'splash';
  static const String login = 'login';
  static const String unlock = 'unlock';
  static const String market = 'market';
  static const String watchlist = 'watchlist';
  static const String portfolio = 'portfolio';
  static const String orders = 'orders';
  static const String orderTicket = 'order-ticket';
  static const String orderConfirmation = 'order-confirmation';
  static const String profile = 'profile';
}

abstract final class RoutePaths {
  static const String splash = '/splash';
  static const String login = '/login';
  static const String unlock = '/unlock';
  static const String market = '/market';
  static const String watchlist = '/watchlist';
  static const String portfolio = '/portfolio';
  static const String orders = '/orders';
  static const String orderTicket = '/order-ticket/:symbol';
  static const String orderConfirmation = '/order-confirmation/:orderId';
  static const String profile = '/profile';

  static String orderTicketFor(String symbol, {String? side}) =>
      side == null ? '/order-ticket/$symbol' : '/order-ticket/$symbol?side=$side';
  static String orderConfirmationFor(String orderId) =>
      '/order-confirmation/$orderId';
}
