import 'package:meta/meta.dart';

import 'money.dart';

/// A GST rate expressed in basis points (1800 = 18.00%).
///
/// Rates are data, not an enum, so the GST master can add notified rates such
/// as 0.25% without an application update.
@immutable
final class GstRate {
  const GstRate.basisPoints(this.basisPoints)
    : assert(basisPoints >= 0 && basisPoints <= 10000);

  factory GstRate.percent(num percent) {
    final scaled = percent * 100;
    final rounded = scaled.round();
    if ((scaled - rounded).abs() > 0.000001) {
      throw ArgumentError.value(
        percent,
        'percent',
        'GST rates support at most two decimal places.',
      );
    }
    return GstRate.basisPoints(rounded);
  }

  static const GstRate exempt = GstRate.basisPoints(0);
  static const GstRate quarter = GstRate.basisPoints(25);
  static const GstRate five = GstRate.basisPoints(500);
  static const GstRate twelve = GstRate.basisPoints(1200);
  static const GstRate eighteen = GstRate.basisPoints(1800);
  static const GstRate twentyEight = GstRate.basisPoints(2800);

  final int basisPoints;

  double get percent => basisPoints / 100;

  @override
  bool operator ==(Object other) =>
      other is GstRate && other.basisPoints == basisPoints;

  @override
  int get hashCode => basisPoints.hashCode;

  @override
  String toString() => '${percent.toStringAsFixed(2)}%';
}

/// A balanced GST calculation for one taxable line or invoice.
@immutable
final class GstComputation {
  const GstComputation._({
    required this.taxableValue,
    required this.rate,
    required this.isInterState,
    required this.cgst,
    required this.sgst,
    required this.igst,
    required this.totalTax,
    required this.invoiceTotal,
  });

  /// Computes tax with paise-exact, half-away-from-zero rounding.
  ///
  /// Intra-state tax is split so that CGST + SGST always equals [totalTax],
  /// even for odd paise totals.
  factory GstComputation.compute({
    required Money taxableValue,
    required GstRate rate,
    required bool isInterState,
  }) {
    final taxPaise = _roundedMultiplyDivide(
      taxableValue.paise,
      rate.basisPoints,
      10000,
    );
    final totalTax = Money.fromPaise(taxPaise);
    final Money cgst;
    final Money sgst;
    final Money igst;
    if (isInterState) {
      cgst = Money.zero;
      sgst = Money.zero;
      igst = totalTax;
    } else {
      cgst = Money.fromPaise(taxPaise ~/ 2);
      sgst = Money.fromPaise(taxPaise - cgst.paise);
      igst = Money.zero;
    }
    return GstComputation._(
      taxableValue: taxableValue,
      rate: rate,
      isInterState: isInterState,
      cgst: cgst,
      sgst: sgst,
      igst: igst,
      totalTax: totalTax,
      invoiceTotal: taxableValue + totalTax,
    );
  }

  final Money taxableValue;
  final GstRate rate;
  final bool isInterState;
  final Money cgst;
  final Money sgst;
  final Money igst;
  final Money totalTax;
  final Money invoiceTotal;
}

int _roundedMultiplyDivide(int value, int multiplier, int divisor) {
  final numerator = value * multiplier;
  final half = divisor ~/ 2;
  if (numerator >= 0) {
    return (numerator + half) ~/ divisor;
  }
  return -((-numerator + half) ~/ divisor);
}
