import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:erp_core/erp_core.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;

part 'app_database.g.dart';

/// Versioning constants shared by the database and the pre-open file guard.
abstract final class ErpDatabaseSchema {
  /// Latest schema shipped by this build.
  ///
  /// History:
  /// - 1: workspace metadata.
  /// - 2: document number sequences.
  static const int currentVersion = 2;

  /// ASCII `DCER`, stored in SQLite's `application_id` header field.
  static const int applicationId = 0x44434552;
}

/// Stable key/value metadata for the workspace.
@DataClassName('AppMetadataRow')
class AppMetadata extends Table {
  TextColumn get key => text()();

  TextColumn get value => text()();

  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{key};
}

/// Document numbering state per type and financial year.
@DataClassName('DocumentSequenceRow')
class DocumentSequences extends Table {
  TextColumn get documentType => text()();

  TextColumn get financialYear => text()();

  TextColumn get prefix => text()();

  IntColumn get nextNumber => integer().withDefault(const Constant(1))();

  IntColumn get width => integer().withDefault(const Constant(4))();

  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{
    documentType,
    financialYear,
  };
}

@DriftDatabase(tables: <Type>[AppMetadata, DocumentSequences])
class ErpDatabase extends _$ErpDatabase {
  ErpDatabase(super.executor);

  /// Opens or creates the database file with ERP durability settings.
  factory ErpDatabase.open(File file) {
    return ErpDatabase(
      NativeDatabase.createInBackground(file, setup: _configureFile),
    );
  }

  /// In-memory database used by tests and diagnostics tools.
  factory ErpDatabase.memory() {
    return ErpDatabase(NativeDatabase.memory(setup: _configureMemory));
  }

  @override
  int get schemaVersion => ErpDatabaseSchema.currentVersion;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (Migrator migrator) async {
      await migrator.createAll();
    },
    onUpgrade: (Migrator migrator, int from, int to) async {
      if (from < 2) {
        await migrator.createTable(documentSequences);
      }

      if (from >= to) {
        return;
      }

      final seconds = DateTime.now().toUtc().millisecondsSinceEpoch ~/ 1000;
      final migratedAt = DateTime.now().toUtc().toIso8601String();
      await customStatement(
        'INSERT OR REPLACE INTO app_metadata (key, value, updated_at) '
        'VALUES (?, ?, ?)',
        <Object?>['database.last_migration_from', '$from', seconds],
      );
      await customStatement(
        'INSERT OR REPLACE INTO app_metadata (key, value, updated_at) '
        'VALUES (?, ?, ?)',
        <Object?>['database.last_migration_to', '$to', seconds],
      );
      await customStatement(
        'INSERT OR REPLACE INTO app_metadata (key, value, updated_at) '
        'VALUES (?, ?, ?)',
        <Object?>['database.last_migration_at', migratedAt, seconds],
      );
    },
    beforeOpen: (OpeningDetails details) async {
      // The setup callback enables foreign keys too. Re-applying here protects
      // callers that supply an executor without the ERP setup function.
      await customStatement('PRAGMA foreign_keys = ON');

      final version = await _pragmaInt('user_version');
      if (version > ErpDatabaseSchema.currentVersion) {
        throw const StorageFailure(
          'This workspace was created by a newer version of Dry Coconut ERP. '
          'Update the app before opening it.',
          code: 'storage_schema_too_new',
        );
      }

      final applicationId = await _pragmaInt('application_id');
      if (applicationId == 0) {
        await customStatement(
          'PRAGMA application_id = ${ErpDatabaseSchema.applicationId}',
        );
      } else if (applicationId != ErpDatabaseSchema.applicationId) {
        throw const StorageFailure(
          'This file is not a Dry Coconut ERP database.',
          code: 'storage_not_erp_database',
        );
      }
    },
  );

  Future<int> _pragmaInt(String pragma) async {
    final row = await customSelect('PRAGMA $pragma').getSingle();
    return row.read<int>(pragma);
  }
}

void _configureFile(sqlite.Database database) {
  database.execute('PRAGMA foreign_keys = ON');
  database.execute('PRAGMA journal_mode = WAL');
  // FULL keeps committed accounting writes durable across power loss.
  database.execute('PRAGMA synchronous = FULL');
  database.execute('PRAGMA busy_timeout = 5000');
}

void _configureMemory(sqlite.Database database) {
  database.execute('PRAGMA foreign_keys = ON');
  database.execute('PRAGMA busy_timeout = 5000');
}
