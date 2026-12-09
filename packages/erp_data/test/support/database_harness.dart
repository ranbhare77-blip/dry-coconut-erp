import 'dart:io';

import 'package:erp_data/erp_data.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;

/// Temporary file database used by persistence and migration tests.
final class FileDatabaseHarness {
  FileDatabaseHarness._(this.directory);

  final Directory directory;

  static Future<FileDatabaseHarness> create() async {
    final directory = await Directory.systemTemp.createTemp('erp_data_test_');
    return FileDatabaseHarness._(directory);
  }

  File get databaseFile => File('${directory.path}/dry_coconut_erp.sqlite');

  Future<ErpDatabase> open() async {
    await DatabaseFileGuard().prepare(databaseFile);
    return ErpDatabase.open(databaseFile);
  }

  Future<void> close() async {
    if (await directory.exists()) {
      await directory.delete(recursive: true);
    }
  }
}

/// Builds the schema that version 1 of the ERP shipped.
Future<void> writeVersionOneDatabase(
  File file, {
  Map<String, String> metadata = const <String, String>{},
}) async {
  final database = sqlite.sqlite3.open(file.path);
  try {
    database.execute(
      'CREATE TABLE app_metadata ('
      'key TEXT NOT NULL, '
      'value TEXT NOT NULL, '
      'updated_at INTEGER NOT NULL, '
      'PRIMARY KEY (key)'
      ')',
    );
    final seconds = DateTime.utc(2026, 6, 1).millisecondsSinceEpoch ~/ 1000;
    for (final entry in metadata.entries) {
      database.execute(
        'INSERT INTO app_metadata (key, value, updated_at) VALUES (?, ?, ?)',
        <Object?>[entry.key, entry.value, seconds],
      );
    }
    database.execute('PRAGMA user_version = 1');
    database.execute(
      'PRAGMA application_id = ${ErpDatabaseSchema.applicationId}',
    );
  } finally {
    database.dispose();
  }
}

Future<void> writeRawDatabase(
  File file, {
  required int schemaVersion,
  required int applicationId,
  bool createTable = false,
}) async {
  final database = sqlite.sqlite3.open(file.path);
  try {
    if (createTable) {
      database.execute('CREATE TABLE unrelated (id INTEGER PRIMARY KEY)');
    }
    database.execute('PRAGMA user_version = $schemaVersion');
    database.execute('PRAGMA application_id = $applicationId');
  } finally {
    database.dispose();
  }
}
