/// Application-wide constants.
abstract final class AppConstants {
  static const String appName = '021 Trade';

  /// Initial simulated wallet balance: ₹10,00,000.00 (100,000,000 paise).
  static const int initialWalletBalancePaise = 100000000;

  // Hive box names
  static const String watchlistBox = 'watchlist_box';
  static const String walletBox = 'wallet_box';
  static const String holdingsBox = 'holdings_box';
  static const String ordersBox = 'orders_box';

  // Hive keys
  static const String watchlistsKey = 'watchlists';
  static const String walletBalanceKey = 'wallet_balance_paise';
  static const String holdingsKey = 'holdings_list';
  static const String ordersKey = 'orders_list';
  static const String notificationsKey = 'notifications_list';

  // SharedPreferences keys
  static const String themeModeKey = 'theme_mode';
  static const String activeWatchlistIdKey = 'active_watchlist_id';
  static const String isLoggedInKey = 'is_logged_in';
  static const String userPhoneKey = 'user_phone_number';
  static const String userPinKey = 'user_pin_code';
  static const String biometricEnabledKey = 'biometric_enabled';
  static const String defaultDemoPin = '123456';
  static const String demoOtp = '123456';
}
