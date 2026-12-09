import 'package:meta/meta.dart';

/// An Indian financial year: 1 April to 31 March.
@immutable
final class FinancialYear implements Comparable<FinancialYear> {
  const FinancialYear(this.startYear)
    : assert(startYear >= 2000 && startYear <= 2100);

  factory FinancialYear.forDate(DateTime date) =>
      FinancialYear(date.month >= 4 ? date.year : date.year - 1);

  /// The calendar year in which this financial year begins.
  final int startYear;

  DateTime get start => DateTime(startYear, 4);

  DateTime get endInclusive => DateTime(startYear + 1, 3, 31);

  DateTime get endExclusive => DateTime(startYear + 1, 4);

  String get label => '$startYear-${(startYear + 1).toString().substring(2)}';

  bool contains(DateTime date) =>
      !date.isBefore(start) && date.isBefore(endExclusive);

  FinancialYear get next => FinancialYear(startYear + 1);

  FinancialYear get previous => FinancialYear(startYear - 1);

  @override
  int compareTo(FinancialYear other) => startYear.compareTo(other.startYear);

  @override
  bool operator ==(Object other) =>
      other is FinancialYear && other.startYear == startYear;

  @override
  int get hashCode => startYear.hashCode;

  @override
  String toString() => 'FY $label';
}
