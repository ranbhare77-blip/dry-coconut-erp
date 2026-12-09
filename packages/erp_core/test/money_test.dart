import 'package:erp_core/erp_core.dart';
import 'package:test/test.dart';

void main() {
  group('Money', () {
    test('parses Indian grouping and currency prefixes exactly', () {
      expect(Money.parse('1,23,456.78').paise, 12345678);
      expect(Money.parse('₹ 5,000').paise, 500000);
      expect(Money.parse('Rs. -250.5').paise, -25050);
      expect(Money.parse('INR 99').paise, 9900);
    });

    test('formats with Indian digit grouping', () {
      expect(Money.fromPaise(12345678).format(), '₹1,23,456.78');
      expect(Money.fromPaise(123456789012).format(), '₹1,23,45,67,890.12');
      expect(Money.fromPaise(-123450).format(), '-₹1,234.50');
      expect(Money.fromPaise(5).format(), '₹0.05');
      expect(Money.fromPaise(500).format(withSymbol: false), '5.00');
    });

    test('rejects malformed input instead of guessing', () {
      expect(() => Money.parse('12.345'), throwsFormatException);
      expect(() => Money.parse('12,34,56.7.8'), throwsFormatException);
      expect(() => Money.parse(''), throwsFormatException);
      expect(Money.tryParse('not money'), isNull);
    });

    test('arithmetic is exact and value-based', () {
      final a = Money.parse('1234.56');
      final b = Money.parse('0.44');
      expect((a + b).format(), '₹1,235.00');
      expect((a - b).format(), '₹1,234.12');
      expect((b * 3).format(), '₹1.32');
      expect((-b).format(), '-₹0.44');
      expect(Money.sum(<Money>[a, b]).paise, 123500);
      expect(a.compareTo(b), greaterThan(0));
      expect(a, Money.fromPaise(123456));
    });

    test('zero behaves as an additive identity', () {
      expect(Money.zero.isZero, isTrue);
      expect((Money.zero + Money.fromPaise(7)).paise, 7);
      expect(Money.zero.format(), '₹0.00');
    });
  });
}
