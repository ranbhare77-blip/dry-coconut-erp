import 'package:meta/meta.dart';

import '../accounting/financial_year.dart';

/// Document types that receive an unbroken, financial-year-scoped number.
///
/// Codes are persisted in the database and must never be renamed. Display
/// labels belong to localisation, not to this domain enum.
enum DocumentKind {
  purchase('purchase'),
  purchaseReturn('purchase_return'),
  sale('sale'),
  saleReturn('sale_return'),
  payment('payment'),
  receipt('receipt'),
  expense('expense'),
  journal('journal');

  const DocumentKind(this.code);

  final String code;

  static DocumentKind? fromCode(String code) {
    for (final kind in DocumentKind.values) {
      if (kind.code == code) {
        return kind;
      }
    }
    return null;
  }
}

/// Numbering state for one document type in one financial year.
@immutable
final class DocumentSequence {
  const DocumentSequence({
    required this.kind,
    required this.financialYear,
    required this.prefix,
    required this.nextNumber,
    required this.width,
    required this.updatedAt,
  }) : assert(prefix.length > 0),
       assert(nextNumber >= 1),
       assert(width >= 1 && width <= 12);

  final DocumentKind kind;
  final FinancialYear financialYear;

  /// Literal text placed before the zero-padded number, for example `PUR/`.
  final String prefix;

  /// The next number that will be issued.
  final int nextNumber;

  /// Minimum digits in the number, for example 4 produces `0007`.
  final int width;

  final DateTime updatedAt;

  /// Formats a sequence number using this sequence's prefix and width.
  String format(int number) {
    if (number < 1) {
      throw ArgumentError.value(number, 'number', 'Must be positive');
    }
    return '$prefix${number.toString().padLeft(width, '0')}';
  }

  /// The number that [nextNumber] would produce.
  String get nextLabel => format(nextNumber);

  /// Returns the state after issuing [nextNumber].
  DocumentSequence advanced(DateTime at) {
    return DocumentSequence(
      kind: kind,
      financialYear: financialYear,
      prefix: prefix,
      nextNumber: nextNumber + 1,
      width: width,
      updatedAt: at,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is DocumentSequence &&
      other.kind == kind &&
      other.financialYear == financialYear &&
      other.prefix == prefix &&
      other.nextNumber == nextNumber &&
      other.width == width &&
      other.updatedAt == updatedAt;

  @override
  int get hashCode =>
      Object.hash(kind, financialYear, prefix, nextNumber, width, updatedAt);

  @override
  String toString() =>
      'DocumentSequence(${kind.code}, ${financialYear.label}, '
      '$prefix, next $nextNumber)';
}

/// A number issued atomically by the database.
@immutable
final class AllocatedDocumentNumber {
  const AllocatedDocumentNumber({
    required this.number,
    required this.kind,
    required this.financialYear,
    required this.sequenceNumber,
  });

  /// The fully formatted document number, for example `PUR/0042`.
  final String number;

  final DocumentKind kind;
  final FinancialYear financialYear;

  /// The unpadded integer that was consumed.
  final int sequenceNumber;

  @override
  String toString() => number;
}

/// Persistent, gap-free document numbering per type and financial year.
abstract interface class DocumentSequenceRepository {
  /// Reads the current sequence, or null when it has never been used.
  Future<DocumentSequence?> read({
    required DocumentKind kind,
    required FinancialYear financialYear,
  });

  /// Creates the sequence with [nextNumber] set to 1 when it is absent.
  ///
  /// An existing sequence is returned unchanged so a prefixed or advanced
  /// sequence can never be silently reset.
  Future<DocumentSequence> ensureSequence({
    required DocumentKind kind,
    required FinancialYear financialYear,
    required String prefix,
    int width = 4,
    DateTime? now,
  });

  /// Atomically consumes and formats the next number.
  ///
  /// Uses a single SQLite `UPDATE ... RETURNING`, so concurrent callers cannot
  /// receive the same number.
  Future<AllocatedDocumentNumber> allocate({
    required DocumentKind kind,
    required FinancialYear financialYear,
    required String prefix,
    int width = 4,
    DateTime? now,
  });
}
