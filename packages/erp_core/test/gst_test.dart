import 'package:erp_core/erp_core.dart';
import 'package:test/test.dart';

void main() {
  group('GstComputation', () {
    test('splits intra-state tax into balanced CGST and SGST', () {
      final result = GstComputation.compute(
        taxableValue: Money.parse('10000'),
        rate: GstRate.eighteen,
        isInterState: false,
      );
      expect(result.totalTax.format(), '₹1,800.00');
      expect(result.cgst.format(), '₹900.00');
      expect(result.sgst.format(), '₹900.00');
      expect(result.igst, Money.zero);
      expect(result.invoiceTotal.format(), '₹11,800.00');
    });

    test('uses IGST for inter-state supply', () {
      final result = GstComputation.compute(
        taxableValue: Money.parse('999.99'),
        rate: GstRate.five,
        isInterState: true,
      );
      expect(result.igst.format(), '₹50.00');
      expect(result.cgst, Money.zero);
      expect(result.totalTax, result.igst);
      expect(result.invoiceTotal.format(), '₹1,049.99');
    });

    test('rounds half away from zero and keeps odd paise balanced', () {
      final small = GstComputation.compute(
        taxableValue: Money.fromPaise(3),
        rate: GstRate.eighteen,
        isInterState: false,
      );
      expect(small.totalTax.paise, 1);
      expect(small.cgst.paise, 0);
      expect(small.sgst.paise, 1);
      expect(small.cgst + small.sgst, small.totalTax);

      final rounded = GstComputation.compute(
        taxableValue: Money.parse('9.99'),
        rate: GstRate.eighteen,
        isInterState: false,
      );
      expect(rounded.totalTax.format(), '₹1.80');
    });

    test('supports exempt and fractional rates', () {
      final exempt = GstComputation.compute(
        taxableValue: Money.parse('5000'),
        rate: GstRate.exempt,
        isInterState: false,
      );
      expect(exempt.totalTax, Money.zero);
      expect(exempt.invoiceTotal, exempt.taxableValue);

      final quarter = GstComputation.compute(
        taxableValue: Money.parse('100'),
        rate: GstRate.quarter,
        isInterState: false,
      );
      expect(quarter.totalTax.format(), '₹0.25');
      expect((quarter.cgst + quarter.sgst), quarter.totalTax);
    });

    test('supports negative taxable values for credit notes', () {
      final credit = GstComputation.compute(
        taxableValue: Money.parse('-999'),
        rate: GstRate.eighteen,
        isInterState: false,
      );
      expect(credit.totalTax.format(), '-₹179.82');
      expect(credit.cgst + credit.sgst, credit.totalTax);
    });
  });

  group('GstRate', () {
    test('converts percentages to basis points', () {
      expect(GstRate.percent(18).basisPoints, 1800);
      expect(GstRate.percent(0.25).percent, 0.25);
      expect(() => GstRate.percent(18.005), throwsArgumentError);
    });
  });
}
