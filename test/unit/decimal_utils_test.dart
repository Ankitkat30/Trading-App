import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app_021/core/utils/currency_formatter.dart';
import 'package:trading_app_021/core/utils/decimal_utils.dart';
import 'package:trading_app_021/core/utils/validators.dart';

void main() {
  group('DecimalUtils', () {
    test('calculates exact order value in paise without floating-point drift', () {
      final total = DecimalUtils.calculateOrderValuePaise(
        pricePaise: 294550, // ₹2,945.50
        quantity: 17,
      );
      expect(total, 5007350); // ₹50,073.50
    });

    test('calculates weighted average price with half-up rounding', () {
      // 10 @ ₹100.00 (10000p) + 5 @ ₹103.00 (10300p)
      // (100000 + 51500) / 15 = 151500 / 15 = 10100p (₹101.00)
      final avg = DecimalUtils.calculateWeightedAveragePricePaise(
        existingQty: 10,
        existingAvgPricePaise: 10000,
        addedQty: 5,
        addedPricePaise: 10300,
      );
      expect(avg, 10100);

      // Half-up rounding check: (1*100 + 1*101)/2 = 201/2 = 100.5 -> 101
      final rounded = DecimalUtils.calculateWeightedAveragePricePaise(
        existingQty: 1,
        existingAvgPricePaise: 100,
        addedQty: 1,
        addedPricePaise: 101,
      );
      expect(rounded, 101);
    });

    test('calculates P&L and basis points accurately', () {
      final pnl = DecimalUtils.calculatePnlPaise(
        currentValuePaise: 125000,
        investedValuePaise: 100000,
      );
      expect(pnl, 25000);

      final bps = DecimalUtils.calculatePercentageBps(
        numeratorPaise: pnl,
        denominatorPaise: 100000,
      );
      expect(bps, 2500); // +25.00%
    });

    test('returns 0 bps when denominator is zero', () {
      expect(
        DecimalUtils.calculatePercentageBps(
          numeratorPaise: 500,
          denominatorPaise: 0,
        ),
        0,
      );
    });
  });

  group('CurrencyFormatter', () {
    test('formats Indian Rupee amounts with lakhs/crores grouping', () {
      expect(CurrencyFormatter.formatInr(12550050), '₹1,25,500.50');
      expect(CurrencyFormatter.formatInr(-45025), '-₹450.25');
      expect(
        CurrencyFormatter.formatInr(10000, showPlusSign: true),
        '+₹100.00',
      );
    });

    test('formats basis points percentages', () {
      expect(CurrencyFormatter.formatPercentageBps(245), '+2.45%');
      expect(CurrencyFormatter.formatPercentageBps(-110), '-1.10%');
      expect(CurrencyFormatter.formatPercentageBps(0), '0.00%');
    });
  });

  group('Validators', () {
    test('rejects invalid order quantities and accepts positive integers', () {
      expect(Validators.validateOrderQuantity(''), isNotNull);
      expect(Validators.validateOrderQuantity('0'), isNotNull);
      expect(Validators.validateOrderQuantity('-5'), isNotNull);
      expect(Validators.validateOrderQuantity('1.5'), isNotNull);
      expect(Validators.validateOrderQuantity('abc'), isNotNull);
      expect(Validators.validateOrderQuantity('10'), isNull);
    });
  });
}
