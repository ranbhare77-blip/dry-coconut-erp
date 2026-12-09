import 'package:erp_data/erp_data.dart';
import 'package:test/test.dart';

import 'support/database_harness.dart';

void main() {
  late FileDatabaseHarness harness;

  setUp(() async {
    harness = await FileDatabaseHarness.create();
    addTearDown(harness.close);
  });

  test('reports a healthy file database with schema 2 and WAL', () async {
    final database = await harness.open();
    addTearDown(database.close);
    final repository = DriftStorageDiagnosticsRepository(
      database,
      databaseFile: harness.databaseFile,
      clock: () => DateTime.utc(2026, 6, 1, 12),
    );

    final diagnostics = await repository.inspect();

    expect(diagnostics.schemaVersion, ErpDatabaseSchema.currentVersion);
    expect(diagnostics.sqliteVersion, isNotEmpty);
    expect(diagnostics.journalMode, 'wal');
    expect(diagnostics.pageSize, greaterThan(0));
    expect(diagnostics.pageCount, greaterThan(0));
    expect(diagnostics.databaseBytes, greaterThan(0));
    expect(diagnostics.usedBytes, greaterThan(0));
    expect(diagnostics.foreignKeysEnabled, isTrue);
    expect(diagnostics.integrityErrors, isEmpty);
    expect(diagnostics.foreignKeyErrors, isEmpty);
    expect(diagnostics.fullCheck, isFalse);
    expect(diagnostics.isHealthy, isTrue);
    expect(diagnostics.checkedAt, DateTime.utc(2026, 6, 1, 12));
  });

  test('full verification uses integrity_check and stays healthy', () async {
    final database = await harness.open();
    addTearDown(database.close);
    final repository = DriftStorageDiagnosticsRepository(database);

    final diagnostics = await repository.verify();

    expect(diagnostics.fullCheck, isTrue);
    expect(diagnostics.isHealthy, isTrue);
    expect(diagnostics.integrityErrors, isEmpty);
  });

  test('detects foreign key violations', () async {
    final database = ErpDatabase.memory();
    addTearDown(database.close);
    await database.customStatement(
      'CREATE TABLE parent (id INTEGER PRIMARY KEY)',
    );
    await database.customStatement(
      'CREATE TABLE child ('
      'id INTEGER PRIMARY KEY, '
      'parent_id INTEGER NOT NULL REFERENCES parent(id)'
      ')',
    );
    await database.customStatement('PRAGMA foreign_keys = OFF');
    await database.customStatement(
      'INSERT INTO child (id, parent_id) VALUES (1, 99)',
    );
    await database.customStatement('PRAGMA foreign_keys = ON');

    final diagnostics = await DriftStorageDiagnosticsRepository(
      database,
    ).verify();

    expect(diagnostics.foreignKeyErrors, isNotEmpty);
    expect(diagnostics.isHealthy, isFalse);
  });

  test('reports memory journal mode without a file', () async {
    final database = ErpDatabase.memory();
    addTearDown(database.close);
    final repository = DriftStorageDiagnosticsRepository(database);

    final diagnostics = await repository.inspect();

    expect(diagnostics.journalMode, 'memory');
    expect(diagnostics.databaseBytes, greaterThan(0));
    expect(diagnostics.isHealthy, isTrue);
  });
}
