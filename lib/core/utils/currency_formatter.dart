import 'package:intl/intl.dart';

/// Formats integer-paise amounts and basis-points percentages for Indian INR display.
abstract final class CurrencyFormatter {
  static final NumberFormat _indianIntFormat = NumberFormat('#,##,##0', 'en_IN');

  /// Formats [paise] as Indian Rupee string, e.g., `₹1,25,500.50` or `-₹450.25`.
  static String formatInr(int paise, {bool showPlusSign = false}) {
    final isNegative = paise < 0;
    final absPaise = paise.abs();
    final rupees = absPaise ~/ 100;
    final cents = (absPaise % 100).toString().padLeft(2, '0');
    final formattedRupees = _indianIntFormat.format(rupees);

    final prefix = isNegative
        ? '-₹'
        : (showPlusSign && paise > 0 ? '+₹' : '₹');
    return '$prefix$formattedRupees.$cents';
  }

  /// Formats compact INR for tight summary headers, e.g. `₹10.00L` or `₹1.25Cr`.
  static String formatCompactInr(int paise) {
    final absPaise = paise.abs();
    final sign = paise < 0 ? '-' : '';
    if (absPaise >= 1000000000) {
      // >= 1 Crore (10^7 rupees = 10^9 paise)
      final whole = absPaise ~/ 1000000000;
      final rem = (absPaise % 1000000000) ~/ 10000000;
      return '$sign₹$whole.${rem.toString().padLeft(2, '0')}Cr';
    }
    if (absPaise >= 10000000) {
      // >= 1 Lakh (10^5 rupees = 10^7 paise)
      final whole = absPaise ~/ 10000000;
      final rem = (absPaise % 10000000) ~/ 100000;
      return '$sign₹$whole.${rem.toString().padLeft(2, '0')}L';
    }
    return formatInr(paise);
  }

  /// Formats basis points (100 bps = 1.00%) as `+2.45%` or `-1.10%`.
  static String formatPercentageBps(int bps, {bool showPlusSign = true}) {
    final isNegative = bps < 0;
    final absBps = bps.abs();
    final whole = absBps ~/ 100;
    final frac = (absBps % 100).toString().padLeft(2, '0');
    final prefix = isNegative
        ? '-'
        : (showPlusSign && bps > 0 ? '+' : '');
    return '$prefix$whole.$frac%';
  }
}
