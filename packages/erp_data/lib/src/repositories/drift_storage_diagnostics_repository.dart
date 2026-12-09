import 'dart:io';

import 'package:erp_core/erp_core.dart';

import '../database/app_database.dart';

/// Reads SQLite pragmas and integrity results without touching business data.
final class DriftStorageDiagnosticsRepository
    implements StorageDiagnosticsRepository {
  DriftStorageDiagnosticsRepository(
    this._database, {
    File? databaseFile,
    DateTime Function()? clock,
  }) : _databaseFile = databaseFile,
       _clock = clock ?? DateTime.now;

  final ErpDatabase _database;
  final File? _databaseFile;
  final DateTime Function() _clock;

  @override
  Future<StorageDiagnostics> inspect() => _collect(fullCheck: false);

  @override
  Future<StorageDiagnostics> verify() => _collect(fullCheck: true);

  Future<StorageDiagnostics> _collect({required bool fullCheck}) async {
    try {
      final schemaVersion = await _readInt('user_version');
      final sqliteVersion =
          (await _database
                  .customSelect('SELECT sqlite_version() AS version')
                  .getSingle())
              .read<String>('version');
      final journalMode = await _readString('journal_mode');
      final pageSize = await _readInt('page_size');
      final pageCount = await _readInt('page_count');
      final freePages = await _readInt('freelist_count');
      final foreignKeysEnabled = await _readInt('foreign_keys') == 1;

      final integrityRows = await _database
          .customSelect(
            fullCheck ? 'PRAGMA integrity_check' : 'PRAGMA quick_check',
          )
          .get();
      final integrityErrors = <String>[
        for (final row in integrityRows)
          if (row.data.values.isNotEmpty &&
              row.data.values.first.toString() != 'ok')
            row.data.values.first.toString(),
      ];

      final foreignKeyRows = await _database
          .customSelect('PRAGMA foreign_key_check')
          .get();
      final foreignKeyErrors = <String>[
        for (final row in foreignKeyRows)
          '${row.data['table']}(${row.data['rowid']}) -> '
              '${row.data['parent']}',
      ];

      final fileBytes = _fileBytes();
      final logicalBytes = pageSize * pageCount;

      return StorageDiagnostics(
        schemaVersion: schemaVersion,
        sqliteVersion: sqliteVersion,
        journalMode: journalMode.toLowerCase(),
        pageSize: pageSize,
        pageCount: pageCount,
        freePages: freePages,
        databaseBytes: fileBytes ?? logicalBytes,
        foreignKeysEnabled: foreignKeysEnabled,
        integrityErrors: integrityErrors,
        foreignKeyErrors: foreignKeyErrors,
        fullCheck: fullCheck,
        checkedAt: _clock().toUtc(),
      );
    } on StorageFailure {
      rethrow;
    } on Object catch (error) {
      throw StorageFailure(
        'The local database health check failed.',
        code: 'storage_diagnostics_failed',
        cause: error,
      );
    }
  }

  Future<int> _readInt(String pragma) async {
    final row = await _database.customSelect('PRAGMA $pragma').getSingle();
    return row.read<int>(pragma);
  }

  Future<String> _readString(String pragma) async {
    final row = await _database.customSelect('PRAGMA $pragma').getSingle();
    return row.read<String>(pragma);
  }

  int? _fileBytes() {
    final file = _databaseFile;
    if (file == null) {
      return null;
    }
    try {
      return file.existsSync() ? file.lengthSync() : null;
    } on FileSystemException {
      return null;
    }
  }
}
