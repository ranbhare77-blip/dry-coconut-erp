import 'package:erp_core/erp_core.dart';
import 'package:test/test.dart';

void main() {
  group('FinancialYear', () {
    test('starts on 1 April and ends on 31 March', () {
      final year = FinancialYear.forDate(DateTime(2026, 4));
      expect(year.startYear, 2026);
      expect(year.label, '2026-27');
      expect(year.start, DateTime(2026, 4));
      expect(year.endInclusive, DateTime(2027, 3, 31));
      expect(year.endExclusive, DateTime(2027, 4));
    });

    test('maps dates around the new year boundary correctly', () {
      expect(FinancialYear.forDate(DateTime(2027, 3, 31)).startYear, 2026);
      expect(FinancialYear.forDate(DateTime(2027, 4)).startYear, 2027);
      expect(FinancialYear.forDate(DateTime(2026, 1, 15)).startYear, 2025);
    });

    test('contains dates using an exclusive April boundary', () {
      final year = FinancialYear(2026);
      expect(year.contains(DateTime(2026, 3, 31, 23, 59)), isFalse);
      expect(year.contains(DateTime(2026, 4)), isTrue);
      expect(year.contains(DateTime(2027, 3, 31, 23, 59)), isTrue);
      expect(year.contains(DateTime(2027, 4)), isFalse);
    });

    test('navigates previous and next years', () {
      final year = FinancialYear(2026);
      expect(year.next.startYear, 2027);
      expect(year.previous.startYear, 2025);
      expect(year, FinancialYear(2026));
      expect(year.compareTo(year.next), lessThan(0));
    });
  });
}
