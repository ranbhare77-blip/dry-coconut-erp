import 'package:meta/meta.dart';

/// An exact rupee amount stored as integer paise.
///
/// Financial calculations never use binary floating point. Paise is a 64-bit
/// integer, which covers amounts far beyond the needs of a trading business.
@immutable
final class Money implements Comparable<Money> {
  const Money.fromPaise(this.paise);

  /// Convenience constructor for non-critical values such as seeds and tests.
  /// Prefer [Money.parse] for user input.
  factory Money.fromRupees(num rupees) =>
      Money.fromPaise((rupees * 100).round());

  /// Parses values such as `1,23,456.78`, `₹ 5000`, `-250.5` or `INR 99`.
  factory Money.parse(String input) {
    var value = input.trim().replaceAll(RegExp(r'[\s,₹]'), '');
    for (final prefix in const <String>['Rs.', 'Rs', 'INR']) {
      if (value.startsWith(prefix)) {
        value = value.substring(prefix.length);
      }
    }
    final match = RegExp(r'^([+-])?(\d+)(?:\.(\d{1,2}))?$').firstMatch(value);
    if (match == null) {
      throw FormatException('Invalid money value', input);
    }
    final negative = match.group(1) == '-';
    final whole = int.parse(match.group(2)!);
    final fraction = (match.group(3) ?? '').padRight(2, '0');
    final amount = whole * 100 + int.parse(fraction);
    return Money.fromPaise(negative ? -amount : amount);
  }

  static Money? tryParse(String input) {
    try {
      return Money.parse(input);
    } on FormatException {
      return null;
    }
  }

  static const Money zero = Money.fromPaise(0);

  static Money sum(Iterable<Money> amounts) =>
      amounts.fold(Money.zero, (total, amount) => total + amount);

  final int paise;

  int get rupees => paise ~/ 100;

  bool get isZero => paise == 0;

  bool get isPositive => paise > 0;

  bool get isNegative => paise < 0;

  Money operator +(Money other) => Money.fromPaise(paise + other.paise);

  Money operator -(Money other) => Money.fromPaise(paise - other.paise);

  Money operator -() => Money.fromPaise(-paise);

  Money operator *(int multiplier) => Money.fromPaise(paise * multiplier);

  Money abs() => Money.fromPaise(paise.abs());

  /// Formats with Indian digit grouping and two decimal places.
  ///
  /// Example: `Money.fromPaise(12345678).format()` -> `₹1,23,456.78`.
  String format({String symbol = '₹', bool withSymbol = true}) {
    final negative = paise < 0;
    final absolute = paise.abs();
    final grouped = _groupIndian((absolute ~/ 100).toString());
    final fraction = (absolute % 100).toString().padLeft(2, '0');
    final sign = negative ? '-' : '';
    final prefix = withSymbol ? symbol : '';
    return '$sign$prefix$grouped.$fraction';
  }

  @override
  int compareTo(Money other) => paise.compareTo(other.paise);

  @override
  bool operator ==(Object other) => other is Money && other.paise == paise;

  @override
  int get hashCode => paise.hashCode;

  @override
  String toString() => format();

  static String _groupIndian(String digits) {
    if (digits.length <= 3) {
      return digits;
    }
    final lastThree = digits.substring(digits.length - 3);
    var remaining = digits.substring(0, digits.length - 3);
    final groups = <String>[];
    while (remaining.length > 2) {
      groups.insert(0, remaining.substring(remaining.length - 2));
      remaining = remaining.substring(0, remaining.length - 2);
    }
    if (remaining.isNotEmpty) {
      groups.insert(0, remaining);
    }
    return '${groups.join(',')},$lastThree';
  }
}
