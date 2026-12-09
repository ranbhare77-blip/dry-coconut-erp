import 'package:erp_core/erp_core.dart';
import 'package:test/test.dart';

void main() {
  group('DocumentKind', () {
    test('round-trips every stable persistence code', () {
      for (final kind in DocumentKind.values) {
        expect(DocumentKind.fromCode(kind.code), kind);
      }
    });

    test('rejects unknown codes', () {
      expect(DocumentKind.fromCode('not_a_document'), isNull);
    });
  });

  group('DocumentSequence', () {
    final sequence = DocumentSequence(
      kind: DocumentKind.purchase,
      financialYear: FinancialYear(2026),
      prefix: 'PUR/',
      nextNumber: 7,
      width: 4,
      updatedAt: DateTime.utc(2026, 6, 1),
    );

    test('pads the next number to the configured width', () {
      expect(sequence.nextLabel, 'PUR/0007');
      expect(sequence.format(42), 'PUR/0042');
      expect(sequence.format(123456), 'PUR/123456');
    });

    test('advances without changing identity or formatting', () {
      final advanced = sequence.advanced(DateTime.utc(2026, 6, 2));
      expect(advanced.kind, DocumentKind.purchase);
      expect(advanced.financialYear, FinancialYear(2026));
      expect(advanced.prefix, 'PUR/');
      expect(advanced.width, 4);
      expect(advanced.nextNumber, 8);
      expect(advanced.nextLabel, 'PUR/0008');
      expect(advanced.updatedAt, DateTime.utc(2026, 6, 2));
    });

    test('rejects non-positive numbers when formatting', () {
      expect(() => sequence.format(0), throwsArgumentError);
      expect(() => sequence.format(-1), throwsArgumentError);
    });

    test('compares every persisted field', () {
      final same = DocumentSequence(
        kind: DocumentKind.purchase,
        financialYear: FinancialYear(2026),
        prefix: 'PUR/',
        nextNumber: 7,
        width: 4,
        updatedAt: DateTime.utc(2026, 6, 1),
      );
      expect(sequence, same);
      expect(sequence.hashCode, same.hashCode);
      expect(sequence, isNot(sequence.advanced(DateTime.utc(2026, 6, 2))));
      expect(sequence.nextLabel, 'PUR/0007');
    });
  });
}
