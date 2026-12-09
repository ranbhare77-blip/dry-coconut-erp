import 'package:meta/meta.dart';

/// A validated Indian Goods and Services Tax identification number.
@immutable
final class Gstin {
  const Gstin._(this.value);

  static final RegExp _pattern = RegExp(
    r'^[0-9]{2}[A-Z]{5}[0-9]{4}[A-Z][1-9A-Z]Z[0-9A-Z]$',
  );

  static const Set<int> _validStateCodes = <int>{
    1,
    2,
    3,
    4,
    5,
    6,
    7,
    8,
    9,
    10,
    11,
    12,
    13,
    14,
    15,
    16,
    17,
    18,
    19,
    20,
    21,
    22,
    23,
    24,
    25,
    26,
    27,
    28,
    29,
    30,
    31,
    32,
    33,
    34,
    35,
    36,
    37,
    38,
    97,
    99,
  };

  factory Gstin.parse(String input) {
    final value = input.trim().toUpperCase();
    if (!_pattern.hasMatch(value)) {
      throw const FormatException('GSTIN must match the 15-character format.');
    }
    final stateCode = int.parse(value.substring(0, 2));
    if (!_validStateCodes.contains(stateCode)) {
      throw const FormatException('Unknown GST state code.');
    }
    final expected = computeCheckDigit(value.substring(0, 14));
    if (value[14] != expected) {
      throw const FormatException('GSTIN check digit is invalid.');
    }
    return Gstin._(value);
  }

  static Gstin? tryParse(String input) {
    try {
      return Gstin.parse(input);
    } on FormatException {
      return null;
    }
  }

  static bool isValid(String input) => tryParse(input) != null;

  /// Computes the 15th character for the first 14 GSTIN characters.
  static String computeCheckDigit(String first14) {
    if (first14.length != 14) {
      throw const FormatException('GSTIN base must be 14 characters.');
    }
    var sum = 0;
    for (var index = 0; index < 14; index++) {
      final product = _base36Value(first14[index]) * (index.isEven ? 1 : 2);
      sum += product ~/ 36 + product % 36;
    }
    final check = (36 - sum % 36) % 36;
    return _base36Character(check);
  }

  final String value;

  String get stateCode => value.substring(0, 2);

  String get pan => value.substring(2, 12);

  String get entityCode => value.substring(12, 13);

  @override
  bool operator ==(Object other) => other is Gstin && other.value == value;

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() => value;

  static int _base36Value(String character) {
    final code = character.codeUnitAt(0);
    if (code >= 48 && code <= 57) {
      return code - 48;
    }
    if (code >= 65 && code <= 90) {
      return code - 55;
    }
    throw FormatException('Invalid GSTIN character: $character');
  }

  static String _base36Character(int value) {
    if (value < 10) {
      return value.toString();
    }
    return String.fromCharCode(value + 55);
  }
}
