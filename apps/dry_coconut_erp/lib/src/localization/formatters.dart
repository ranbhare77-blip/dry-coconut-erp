import 'package:erp_core/erp_core.dart';

/// Formats paise as Indian rupees, for example `₹1,23,456.78`.
String formatMoney(int paise, {bool withSymbol = true}) =>
    Money.fromPaise(paise).format(withSymbol: withSymbol);

/// Compact quantity formatting without noisy trailing zeros.
String formatQty(double value) {
  if (value.isNaN || value.isInfinite) {
    return '—';
  }
  if ((value - value.roundToDouble()).abs() < 0.000001) {
    return value.round().toString();
  }
  return value
      .toStringAsFixed(3)
      .replaceFirst(RegExp(r'0+$'), '')
      .replaceFirst(RegExp(r'\.$'), '');
}

String formatRate(double value) => formatQty(value);

/// Numeric day/month/year keeps both English and Marathi unambiguous.
String formatDate(DateTime value) {
  final local = value.toLocal();
  return '${_two(local.day)}/${_two(local.month)}/${local.year}';
}

String formatDateTime(DateTime value) {
  final local = value.toLocal();
  return '${formatDate(local)} ${_two(local.hour)}:${_two(local.minute)}';
}

String formatTimestamp(DateTime value) {
  final local = value.toLocal();
  return '${formatDate(local)} · ${_two(local.hour)}:${_two(local.minute)}';
}

String _two(int value) => value.toString().padLeft(2, '0');

int parseMoneyPaise(String input) {
  final trimmed = input.trim();
  if (trimmed.isEmpty) {
    return 0;
  }
  return Money.parse(trimmed).paise;
}

int? tryParseMoneyPaise(String input) {
  final trimmed = input.trim();
  if (trimmed.isEmpty) {
    return 0;
  }
  return Money.tryParse(trimmed)?.paise;
}

double parseQty(String input) {
  final trimmed = input.trim().replaceAll(',', '');
  if (trimmed.isEmpty) {
    return 0;
  }
  final value = double.tryParse(trimmed);
  if (value == null || value.isNaN || value.isInfinite) {
    throw const FormatException('Invalid quantity');
  }
  return value;
}

/// First day of the financial year that contains [date] (1 April).
DateTime financialYearStart(DateTime date) {
  return date.month >= 4 ? DateTime(date.year, 4) : DateTime(date.year - 1, 4);
}

String financialYearLabel(DateTime date) => FinancialYear.forDate(date).label;
