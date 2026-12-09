import 'package:erp_core/erp_core.dart';
import 'package:erp_data/erp_data.dart';
import 'package:test/test.dart';

void main() {
  late ErpDatabase database;
  late DriftDocumentSequenceRepository repository;
  final financialYear = FinancialYear(2026);
  final now = DateTime.utc(2026, 6, 1, 9);

  setUp(() {
    database = ErpDatabase.memory();
    repository = DriftDocumentSequenceRepository(database, clock: () => now);
  });

  tearDown(() async {
    await database.close();
  });

  test('reads null before a sequence is created', () async {
    final sequence = await repository.read(
      kind: DocumentKind.purchase,
      financialYear: financialYear,
    );
    expect(sequence, isNull);
  });

  test(
    'creates a sequence at number one and keeps it on repeat calls',
    () async {
      final created = await repository.ensureSequence(
        kind: DocumentKind.purchase,
        financialYear: financialYear,
        prefix: 'PUR/',
        width: 4,
      );
      expect(created.nextNumber, 1);
      expect(created.prefix, 'PUR/');
      expect(created.width, 4);
      expect(created.nextLabel, 'PUR/0001');

      final repeated = await repository.ensureSequence(
        kind: DocumentKind.purchase,
        financialYear: financialYear,
        prefix: 'OTHER/',
        width: 9,
      );
      expect(repeated.prefix, 'PUR/');
      expect(repeated.width, 4);
      expect(repeated.nextNumber, 1);
    },
  );

  test('allocates formatted, consecutive numbers', () async {
    final first = await repository.allocate(
      kind: DocumentKind.sale,
      financialYear: financialYear,
      prefix: 'SAL/',
      width: 4,
    );
    final second = await repository.allocate(
      kind: DocumentKind.sale,
      financialYear: financialYear,
      prefix: 'SAL/',
      width: 4,
    );

    expect(first.number, 'SAL/0001');
    expect(first.sequenceNumber, 1);
    expect(second.number, 'SAL/0002');
    expect(second.sequenceNumber, 2);
  });

  test(
    'never resets an advanced sequence when ensure is called again',
    () async {
      await repository.allocate(
        kind: DocumentKind.receipt,
        financialYear: financialYear,
        prefix: 'RCPT-',
        width: 8,
      );
      final stored = await repository.ensureSequence(
        kind: DocumentKind.receipt,
        financialYear: financialYear,
        prefix: 'RCPT-',
        width: 8,
      );
      expect(stored.nextNumber, 2);

      final next = await repository.allocate(
        kind: DocumentKind.receipt,
        financialYear: financialYear,
        prefix: 'RCPT-',
        width: 8,
      );
      expect(next.number, 'RCPT-00000002');
    },
  );

  test('isolates sequences by financial year and document type', () async {
    final sale2026 = await repository.allocate(
      kind: DocumentKind.sale,
      financialYear: financialYear,
      prefix: 'SAL/26-27/',
    );
    final sale2027 = await repository.allocate(
      kind: DocumentKind.sale,
      financialYear: financialYear.next,
      prefix: 'SAL/27-28/',
    );
    final journal2026 = await repository.allocate(
      kind: DocumentKind.journal,
      financialYear: financialYear,
      prefix: 'JRN/',
    );

    expect(sale2026.number, 'SAL/26-27/0001');
    expect(sale2027.number, 'SAL/27-28/0001');
    expect(journal2026.number, 'JRN/0001');
  });

  test('allocates unique numbers under concurrent requests', () async {
    final results = await Future.wait(
      List<Future<AllocatedDocumentNumber>>.generate(
        40,
        (_) => repository.allocate(
          kind: DocumentKind.purchaseReturn,
          financialYear: financialYear,
          prefix: 'PRT/',
          width: 5,
        ),
      ),
    );

    final numbers = results.map((result) => result.sequenceNumber).toList();
    expect(numbers.toSet().length, results.length);
    expect(numbers.reduce((a, b) => a < b ? a : b), 1);
    expect(numbers.reduce((a, b) => a > b ? a : b), results.length);

    final stored = await repository.read(
      kind: DocumentKind.purchaseReturn,
      financialYear: financialYear,
    );
    expect(stored!.nextNumber, results.length + 1);
  });

  test('trims prefixes and rejects invalid formatting input', () async {
    final trimmed = await repository.ensureSequence(
      kind: DocumentKind.expense,
      financialYear: financialYear,
      prefix: '  EXP/  ',
    );
    expect(trimmed.prefix, 'EXP/');

    await expectLater(
      repository.ensureSequence(
        kind: DocumentKind.expense,
        financialYear: financialYear,
        prefix: '   ',
      ),
      throwsA(isA<ValidationFailure>()),
    );
    await expectLater(
      repository.allocate(
        kind: DocumentKind.expense,
        financialYear: financialYear,
        prefix: 'EXP/',
        width: 0,
      ),
      throwsA(isA<ValidationFailure>()),
    );
    await expectLater(
      repository.allocate(
        kind: DocumentKind.expense,
        financialYear: financialYear,
        prefix: 'EXP/',
        width: 13,
      ),
      throwsA(isA<ValidationFailure>()),
    );
    await expectLater(
      repository.ensureSequence(
        kind: DocumentKind.expense,
        financialYear: financialYear,
        prefix: 'A' * 41,
      ),
      throwsA(isA<ValidationFailure>()),
    );
  });
}
