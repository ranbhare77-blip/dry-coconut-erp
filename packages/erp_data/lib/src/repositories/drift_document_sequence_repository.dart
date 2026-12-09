import 'package:drift/drift.dart';
import 'package:erp_core/erp_core.dart';

import '../database/app_database.dart';

/// SQLite-backed document numbering with atomic allocation.
final class DriftDocumentSequenceRepository
    implements DocumentSequenceRepository {
  DriftDocumentSequenceRepository(this._database, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final ErpDatabase _database;
  final DateTime Function() _clock;

  @override
  Future<DocumentSequence?> read({
    required DocumentKind kind,
    required FinancialYear financialYear,
  }) {
    return _read(kind, financialYear);
  }

  @override
  Future<DocumentSequence> ensureSequence({
    required DocumentKind kind,
    required FinancialYear financialYear,
    required String prefix,
    int width = 4,
    DateTime? now,
  }) async {
    final normalizedPrefix = _normalizePrefix(prefix);
    _validateWidth(width);
    final timestamp = (now ?? _clock()).toUtc();

    try {
      return await _database.transaction(
        () => _ensure(
          kind: kind,
          financialYear: financialYear,
          prefix: normalizedPrefix,
          width: width,
          now: timestamp,
        ),
      );
    } on AppFailure {
      rethrow;
    } on Object catch (error) {
      throw StorageFailure(
        'The document number sequence could not be saved.',
        code: 'storage_sequence_failed',
        cause: error,
      );
    }
  }

  @override
  Future<AllocatedDocumentNumber> allocate({
    required DocumentKind kind,
    required FinancialYear financialYear,
    required String prefix,
    int width = 4,
    DateTime? now,
  }) async {
    final normalizedPrefix = _normalizePrefix(prefix);
    _validateWidth(width);
    final timestamp = (now ?? _clock()).toUtc();

    try {
      return await _database.transaction(() async {
        await _ensure(
          kind: kind,
          financialYear: financialYear,
          prefix: normalizedPrefix,
          width: width,
          now: timestamp,
        );

        final row = await _database
            .customSelect(
              'UPDATE document_sequences '
              'SET next_number = next_number + 1, updated_at = ? '
              'WHERE document_type = ? AND financial_year = ? '
              'RETURNING prefix, width, next_number - 1 AS allocated_number',
              variables: <Variable<Object>>[
                Variable.withDateTime(timestamp),
                Variable.withString(kind.code),
                Variable.withString(financialYear.label),
              ],
            )
            .getSingle();

        final sequenceNumber = row.read<int>('allocated_number');
        final actualPrefix = row.read<String>('prefix');
        final actualWidth = row.read<int>('width');

        return AllocatedDocumentNumber(
          number:
              '$actualPrefix'
              '${sequenceNumber.toString().padLeft(actualWidth, '0')}',
          kind: kind,
          financialYear: financialYear,
          sequenceNumber: sequenceNumber,
        );
      });
    } on AppFailure {
      rethrow;
    } on Object catch (error) {
      throw StorageFailure(
        'The next document number could not be allocated.',
        code: 'storage_sequence_failed',
        cause: error,
      );
    }
  }

  Future<DocumentSequence?> _read(
    DocumentKind kind,
    FinancialYear financialYear,
  ) async {
    final row =
        await (_database.select(_database.documentSequences)..where(
              (table) =>
                  table.documentType.equals(kind.code) &
                  table.financialYear.equals(financialYear.label),
            ))
            .getSingleOrNull();
    if (row == null) {
      return null;
    }
    return DocumentSequence(
      kind: kind,
      financialYear: financialYear,
      prefix: row.prefix,
      nextNumber: row.nextNumber,
      width: row.width,
      updatedAt: row.updatedAt.toUtc(),
    );
  }

  Future<DocumentSequence> _ensure({
    required DocumentKind kind,
    required FinancialYear financialYear,
    required String prefix,
    required int width,
    required DateTime now,
  }) async {
    final existing = await _read(kind, financialYear);
    if (existing != null) {
      return existing;
    }

    await _database
        .into(_database.documentSequences)
        .insert(
          DocumentSequencesCompanion.insert(
            documentType: kind.code,
            financialYear: financialYear.label,
            prefix: prefix,
            nextNumber: const Value<int>(1),
            width: Value<int>(width),
            updatedAt: now,
          ),
          mode: InsertMode.insertOrIgnore,
        );

    final created = await _read(kind, financialYear);
    if (created == null) {
      throw const StorageFailure(
        'The document number sequence could not be created.',
        code: 'storage_sequence_failed',
      );
    }
    return created;
  }

  String _normalizePrefix(String prefix) {
    final normalized = prefix.trim();
    if (normalized.isEmpty) {
      throw const ValidationFailure('A document prefix is required.');
    }
    if (normalized.length > 40) {
      throw const ValidationFailure(
        'A document prefix cannot exceed 40 characters.',
      );
    }
    if (normalized.contains(RegExp(r'[\u0000-\u001f]'))) {
      throw const ValidationFailure(
        'A document prefix cannot contain control characters.',
      );
    }
    return normalized;
  }

  void _validateWidth(int width) {
    if (width < 1 || width > 12) {
      throw const ValidationFailure(
        'A document number width must be between 1 and 12 digits.',
      );
    }
  }
}
