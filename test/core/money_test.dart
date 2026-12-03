import 'package:expense_manager/core/domain/money.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Money (NFR-03 & Section 5 edge cases)', () {
    test('zero, negative, and very large paise values', () {
      expect(Money.zero.isZero, isTrue);
      expect(Money.zero.formatIndian(), '₹0');

      const neg = Money.fromPaise(-12550);
      expect(neg.isNegative, isTrue);
      expect(neg.formatIndian(), '-₹125.50');
      expect(neg.abs(), const Money.fromPaise(12550));
      expect(neg.clampZero(), Money.zero);

      // 100 crore = 1,00,00,00,000 rupees = 100000000000 paise
      const large = Money.fromRupees(1000000000);
      expect(large.formatIndian(), '₹1,00,00,00,000');
    });

    test('parses decimal strings without floating point', () {
      expect(Money.parse('1234.56'), const Money.fromPaise(123456));
      expect(Money.parse('1,23,456.7'), const Money.fromPaise(12345670));
      expect(Money.parse('₹500'), const Money.fromPaise(50000));
      expect(Money.parse('-42.05'), const Money.fromPaise(-4205));
      expect(Money.parse('10.125'), const Money.fromPaise(1013));
      expect(Money.parse('10.124'), const Money.fromPaise(1012));
    });

    test('Indian lakh/crore grouping', () {
      expect(const Money.fromRupees(999).formatIndian(), '₹999');
      expect(const Money.fromRupees(1000).formatIndian(), '₹1,000');
      expect(const Money.fromRupees(123456).formatIndian(), '₹1,23,456');
      expect(const Money.fromRupees(12345678).formatIndian(), '₹1,23,45,678');
    });

    test('split remainders add strictly to total (Section 5)', () {
      const total = Money.fromPaise(100); // ₹1.00 split 3 ways equally
      final parts = total.allocateByWeights([1, 1, 1]);
      expect(parts.map((m) => m.paise).toList(), [34, 33, 33]);
      final sum = parts.fold<Money>(Money.zero, (a, b) => a + b);
      expect(sum, total);

      // Percentage-like weights not totalling 100 (e.g. 50, 30, 10)
      const salary = Money.fromRupees(60000);
      final alloc = salary.allocateByWeights([50, 30, 10]);
      expect(alloc.fold<Money>(Money.zero, (a, b) => a + b), salary);
    });
  });
}

