import 'package:equatable/equatable.dart';

import 'package:trading_app_021/core/utils/currency_formatter.dart';

/// Immutable exact-paise monetary value object (1 INR = 100 paise).
///
/// Eliminates IEEE-754 floating-point drift across all financial operations.
class Money extends Equatable {
  const Money(this.paise);

  factory Money.fromRupees(int rupees) => Money(rupees * 100);

  static const Money zero = Money(0);

  final int paise;

  Money operator +(Money other) => Money(paise + other.paise);
  Money operator -(Money other) => Money(paise - other.paise);

  Money multiplyByQuantity(int quantity) => Money(
    DecimalUtils.calculateOrderValuePaise(pricePaise: paise, quantity: quantity),
  );

  int percentageBpsOf(Money denominator) => DecimalUtils.calculatePercentageBps(
    numeratorPaise: paise,
    denominatorPaise: denominator.paise,
  );

  String get formatted => CurrencyFormatter.formatInr(paise);

  @override
  List<Object?> get props => [paise];
}

/// Exact integer-paise financial arithmetic utilities.
///
/// All monetary values are represented in integer paise (1 INR = 100 paise)
/// to eliminate IEEE-754 floating-point drift. Intermediate multiplications
/// and divisions use [BigInt] with half-up rounding.
abstract final class DecimalUtils {
  /// Calculates exact order value in paise: [pricePaise] * [quantity].
  static int calculateOrderValuePaise({
    required int pricePaise,
    required int quantity,
  }) {
    if (pricePaise < 0 || quantity < 0) {
      throw ArgumentError('Price and quantity must be non-negative.');
    }
    final result = BigInt.from(pricePaise) * BigInt.from(quantity);
    return result.toInt();
  }

  /// Calculates weighted average purchase price in paise using half-up rounding.
  ///
  /// Formula:
  /// `((existingQty * existingAvgPricePaise) + (addedQty * addedPricePaise)) / totalQty`
  static int calculateWeightedAveragePricePaise({
    required int existingQty,
    required int existingAvgPricePaise,
    required int addedQty,
    required int addedPricePaise,
  }) {
    final totalQty = existingQty + addedQty;
    if (totalQty <= 0) {
      throw ArgumentError('Total quantity must be positive.');
    }
    final numerator =
        (BigInt.from(existingQty) * BigInt.from(existingAvgPricePaise)) +
        (BigInt.from(addedQty) * BigInt.from(addedPricePaise));
    return _divideHalfUp(numerator, BigInt.from(totalQty));
  }

  /// Calculates unrealized or realized P&L in paise.
  static int calculatePnlPaise({
    required int currentValuePaise,
    required int investedValuePaise,
  }) {
    return currentValuePaise - investedValuePaise;
  }

  /// Calculates percentage change in basis points (100 bps = 1.00%).
  ///
  /// Example: +2.45% is returned as `245`.
  /// Returns `0` when [denominatorPaise] is zero.
  static int calculatePercentageBps({
    required int numeratorPaise,
    required int denominatorPaise,
  }) {
    if (denominatorPaise == 0) return 0;
    final scaled = BigInt.from(numeratorPaise) * BigInt.from(10000);
    return _divideHalfUp(scaled, BigInt.from(denominatorPaise));
  }

  /// Applies a basis-points delta to [basePricePaise], clamped to [minPricePaise].
  static int applyBpsDelta({
    required int basePricePaise,
    required int deltaBps,
    required int minPricePaise,
  }) {
    final delta = _divideHalfUp(
      BigInt.from(basePricePaise) * BigInt.from(deltaBps),
      BigInt.from(10000),
    );
    final next = basePricePaise + delta;
    return next < minPricePaise ? minPricePaise : next;
  }

  static int _divideHalfUp(BigInt numerator, BigInt denominator) {
    final isNegative = numerator.isNegative != denominator.isNegative;
    final absNum = numerator.abs();
    final absDen = denominator.abs();
    final quotient = absNum ~/ absDen;
    final remainder = absNum % absDen;
    final doubledRemainder = remainder * BigInt.two;
    final rounded = doubledRemainder >= absDen ? quotient + BigInt.one : quotient;
    return (isNegative ? -rounded : rounded).toInt();
  }
}
