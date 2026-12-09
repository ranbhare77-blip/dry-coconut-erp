import 'dart:io';

import 'package:erp_core/erp_core.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;

import 'app_database.dart';

/// What the application should do with the database file before opening it.
enum DatabaseFileAction { create, open, upgrade }

/// Result of inspecting the database file's header before Drift opens it.
final class DatabasePreparation {
  const DatabasePreparation({
    required this.action,
    required this.existingVersion,
    required this.targetVersion,
    this.backupPath,
  });

  final DatabaseFileAction action;
  final int? existingVersion;
  final int targetVersion;
  final String? backupPath;

  bool get didBackup => backupPath != null;

  @override
  String toString() =>
      'DatabasePreparation($action, existing $existingVersion, '
      'target $targetVersion, backup: $backupPath)';
}

/// Protects the local database before Drift opens or migrates it.
///
/// - Refuses files written by a newer schema instead of corrupting them.
/// - Refuses unrelated SQLite files.
/// - Copies the file to `backups/` before any upgrade.
class DatabaseFileGuard {
  DatabaseFileGuard({DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final DateTime Function() _clock;

  Future<DatabasePreparation> prepare(File file) async {
    await file.parent.create(recursive: true);

    if (!await file.exists()) {
      return const DatabasePreparation(
        action: DatabaseFileAction.create,
        existingVersion: null,
        targetVersion: ErpDatabaseSchema.currentVersion,
      );
    }

    if (await file.length() == 0) {
      return const DatabasePreparation(
        action: DatabaseFileAction.create,
        existingVersion: null,
        targetVersion: ErpDatabaseSchema.currentVersion,
      );
    }

    sqlite.Database? database;
    try {
      database = sqlite.sqlite3.open(file.path, mode: sqlite.OpenMode.readOnly);
      final version = _readInt(database, 'user_version');
      final applicationId = _readInt(database, 'application_id');

      if (applicationId != 0 &&
          applicationId != ErpDatabaseSchema.applicationId) {
        throw const StorageFailure(
          'This file is not a Dry Coconut ERP database.',
          code: 'storage_not_erp_database',
        );
      }

      if (version >= 1 && applicationId != ErpDatabaseSchema.applicationId) {
        throw const StorageFailure(
          'This SQLite file was not created by Dry Coconut ERP.',
          code: 'storage_not_erp_database',
        );
      }

      if (version > ErpDatabaseSchema.currentVersion) {
        throw StorageFailure(
          'This workspace uses database schema $version, but this build '
          'supports up to ${ErpDatabaseSchema.currentVersion}. Update the app '
          'before opening it.',
          code: 'storage_schema_too_new',
        );
      }

      if (version == ErpDatabaseSchema.currentVersion) {
        return DatabasePreparation(
          action: DatabaseFileAction.open,
          existingVersion: version,
          targetVersion: ErpDatabaseSchema.currentVersion,
        );
      }

      if (version < 1) {
        final userTables = _readQueryInt(
          database,
          'SELECT count(*) AS value FROM sqlite_master '
          'WHERE type = \'table\' AND name NOT LIKE \'sqlite_%\'',
        );
        if (userTables > 0) {
          throw const StorageFailure(
            'This SQLite file was not created by Dry Coconut ERP.',
            code: 'storage_unrecognized_file',
          );
        }
        return const DatabasePreparation(
          action: DatabaseFileAction.create,
          existingVersion: null,
          targetVersion: ErpDatabaseSchema.currentVersion,
        );
      }

      // Close the read-only connection before checkpointing and copying so no
      // other handle can keep WAL state alive during the backup.
      database.dispose();
      database = null;

      // A previous run may have crashed with committed pages still in the WAL.
      // Checkpointing first makes the copied file a complete snapshot.
      await _checkpoint(file);

      final backupPath = await _backup(
        file,
        fromVersion: version,
        targetVersion: ErpDatabaseSchema.currentVersion,
      );
      return DatabasePreparation(
        action: DatabaseFileAction.upgrade,
        existingVersion: version,
        targetVersion: ErpDatabaseSchema.currentVersion,
        backupPath: backupPath,
      );
    } on StorageFailure {
      rethrow;
    } on Object catch (error) {
      throw StorageFailure(
        'The local database could not be read safely.',
        code: 'storage_unreadable',
        cause: error,
      );
    } finally {
      database?.dispose();
    }
  }

  int _readInt(sqlite.Database database, String pragma) {
    final rows = database.select('PRAGMA $pragma');
    if (rows.isEmpty) {
      return 0;
    }
    final value = rows.first[pragma];
    return value is int ? value : 0;
  }

  int _readQueryInt(sqlite.Database database, String sql) {
    final rows = database.select(sql);
    if (rows.isEmpty) {
      return 0;
    }
    final value = rows.first['value'];
    return value is int ? value : 0;
  }

  Future<void> _checkpoint(File file) async {
    sqlite.Database? connection;
    try {
      connection = sqlite.sqlite3.open(file.path);
      connection.execute('PRAGMA busy_timeout = 5000');
      connection.execute('PRAGMA wal_checkpoint(TRUNCATE)');
    } on Object catch (error) {
      throw StorageFailure(
        'The local database could not be prepared for a safe backup.',
        code: 'storage_backup_failed',
        cause: error,
      );
    } finally {
      connection?.dispose();
    }
  }

  Future<String> _backup(
    File source, {
    required int fromVersion,
    required int targetVersion,
  }) async {
    final separator = Platform.pathSeparator;
    final directory = Directory('${source.parent.path}${separator}backups');
    await directory.create(recursive: true);

    final stamp = _clock().toUtc().toIso8601String().replaceAll(
      RegExp('[:.]'),
      '-',
    );
    final name = source.uri.pathSegments.last;
    final target = File(
      '${directory.path}$separator'
      '$name-before-v$fromVersion-to-v$targetVersion-$stamp.sqlite',
    );
    final temporary = File('${target.path}.tmp');

    await source.copy(temporary.path);
    final sourceLength = await source.length();
    final copyLength = await temporary.length();
    if (sourceLength != copyLength) {
      await temporary.delete();
      throw const StorageFailure(
        'A safety copy of the local database could not be completed.',
        code: 'storage_backup_failed',
      );
    }
    await temporary.rename(target.path);
    return target.path;
  }
}
