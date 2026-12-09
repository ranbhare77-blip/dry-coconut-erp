import 'dart:io';

import 'package:erp_core/erp_core.dart';
import 'package:erp_data/erp_data.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;
import 'package:test/test.dart';

import 'support/database_harness.dart';

void main() {
  late FileDatabaseHarness harness;

  setUp(() async {
    harness = await FileDatabaseHarness.create();
    addTearDown(harness.close);
  });

  test('creates a missing database without a backup', () async {
    final preparation = await DatabaseFileGuard().prepare(harness.databaseFile);

    expect(preparation.action, DatabaseFileAction.create);
    expect(preparation.existingVersion, isNull);
    expect(preparation.targetVersion, ErpDatabaseSchema.currentVersion);
    expect(preparation.backupPath, isNull);
    expect(await harness.databaseFile.parent.exists(), isTrue);
  });

  test('treats a zero-byte file as a new database', () async {
    await harness.databaseFile.writeAsBytes(const <int>[]);

    final preparation = await DatabaseFileGuard().prepare(harness.databaseFile);

    expect(preparation.action, DatabaseFileAction.create);
  });

  test('opens a current database with the ERP application id', () async {
    final database = ErpDatabase.open(harness.databaseFile);
    await database.customSelect('PRAGMA user_version').getSingle();
    await database.close();

    final preparation = await DatabaseFileGuard().prepare(harness.databaseFile);

    expect(preparation.action, DatabaseFileAction.open);
    expect(preparation.existingVersion, ErpDatabaseSchema.currentVersion);
    expect(preparation.didBackup, isFalse);
  });

  test('backs up a version 1 database before upgrading', () async {
    await writeVersionOneDatabase(
      harness.databaseFile,
      metadata: <String, String>{'workspace.installation_id': 'legacy-id'},
    );

    final preparation = await DatabaseFileGuard(
      clock: () => DateTime.utc(2026, 6, 1, 12, 30),
    ).prepare(harness.databaseFile);

    expect(preparation.action, DatabaseFileAction.upgrade);
    expect(preparation.existingVersion, 1);
    expect(preparation.targetVersion, ErpDatabaseSchema.currentVersion);
    expect(preparation.backupPath, isNotNull);
    final backup = File(preparation.backupPath!);
    expect(await backup.exists(), isTrue);
    expect(await backup.length(), await harness.databaseFile.length());

    final raw = sqlite.sqlite3.open(
      backup.path,
      mode: sqlite.OpenMode.readOnly,
    );
    try {
      expect(raw.select('PRAGMA user_version').first['user_version'], 1);
      final row = raw.select(
        'SELECT value FROM app_metadata WHERE key = ?',
        <Object?>['workspace.installation_id'],
      ).first;
      expect(row['value'], 'legacy-id');
    } finally {
      raw.dispose();
    }
  });

  test('includes committed WAL pages in the upgrade backup', () async {
    final writer = sqlite.sqlite3.open(harness.databaseFile.path);
    try {
      writer.execute('PRAGMA journal_mode = WAL');
      writer.execute(
        'CREATE TABLE app_metadata ('
        'key TEXT NOT NULL, '
        'value TEXT NOT NULL, '
        'updated_at INTEGER NOT NULL, '
        'PRIMARY KEY (key)'
        ')',
      );
      writer.execute(
        'INSERT INTO app_metadata (key, value, updated_at) VALUES (?, ?, ?)',
        <Object?>['wal.row', 'committed-in-wal', 1],
      );
      writer.execute('PRAGMA user_version = 1');
      writer.execute(
        'PRAGMA application_id = ${ErpDatabaseSchema.applicationId}',
      );

      // The writer stays open, so committed pages are still in the WAL when
      // the guard prepares the upgrade.
      final preparation = await DatabaseFileGuard().prepare(
        harness.databaseFile,
      );
      expect(preparation.action, DatabaseFileAction.upgrade);

      final backup = sqlite.sqlite3.open(
        preparation.backupPath!,
        mode: sqlite.OpenMode.readOnly,
      );
      try {
        final row = backup.select(
          'SELECT value FROM app_metadata WHERE key = ?',
          <Object?>['wal.row'],
        ).first;
        expect(row['value'], 'committed-in-wal');
      } finally {
        backup.dispose();
      }
    } finally {
      writer.dispose();
    }
  });

  test('refuses a database written by a newer app version', () async {
    await writeRawDatabase(
      harness.databaseFile,
      schemaVersion: ErpDatabaseSchema.currentVersion + 1,
      applicationId: ErpDatabaseSchema.applicationId,
    );

    await expectLater(
      DatabaseFileGuard().prepare(harness.databaseFile),
      throwsA(
        isA<StorageFailure>().having(
          (failure) => failure.code,
          'code',
          'storage_schema_too_new',
        ),
      ),
    );
  });

  test(
    'refuses a versioned SQLite file without the ERP application id',
    () async {
      await writeRawDatabase(
        harness.databaseFile,
        schemaVersion: 1,
        applicationId: 0,
        createTable: true,
      );

      await expectLater(
        DatabaseFileGuard().prepare(harness.databaseFile),
        throwsA(
          isA<StorageFailure>().having(
            (failure) => failure.code,
            'code',
            'storage_not_erp_database',
          ),
        ),
      );
    },
  );

  test('refuses a SQLite file owned by another application', () async {
    await writeRawDatabase(
      harness.databaseFile,
      schemaVersion: ErpDatabaseSchema.currentVersion,
      applicationId: 0x12345678,
    );

    await expectLater(
      DatabaseFileGuard().prepare(harness.databaseFile),
      throwsA(
        isA<StorageFailure>().having(
          (failure) => failure.code,
          'code',
          'storage_not_erp_database',
        ),
      ),
    );
  });

  test('refuses an unrelated unversioned SQLite file', () async {
    await writeRawDatabase(
      harness.databaseFile,
      schemaVersion: 0,
      applicationId: 0,
      createTable: true,
    );

    await expectLater(
      DatabaseFileGuard().prepare(harness.databaseFile),
      throwsA(
        isA<StorageFailure>().having(
          (failure) => failure.code,
          'code',
          'storage_unrecognized_file',
        ),
      ),
    );
  });

  test('refuses a file that is not SQLite', () async {
    await harness.databaseFile.writeAsString('not a database at all');

    await expectLater(
      DatabaseFileGuard().prepare(harness.databaseFile),
      throwsA(
        isA<StorageFailure>().having(
          (failure) => failure.code,
          'code',
          'storage_unreadable',
        ),
      ),
    );
  });
}
