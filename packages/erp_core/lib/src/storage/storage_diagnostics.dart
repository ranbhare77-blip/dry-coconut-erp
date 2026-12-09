import 'package:meta/meta.dart';

/// The result of a local database integrity inspection.
@immutable
final class StorageDiagnostics {
  const StorageDiagnostics({
    required this.schemaVersion,
    required this.sqliteVersion,
    required this.journalMode,
    required this.pageSize,
    required this.pageCount,
    required this.freePages,
    required this.databaseBytes,
    required this.foreignKeysEnabled,
    required this.integrityErrors,
    required this.foreignKeyErrors,
    required this.fullCheck,
    required this.checkedAt,
  });

  /// Schema version reported by SQLite's `user_version` pragma.
  final int schemaVersion;

  /// Version reported by the bundled SQLite engine.
  final String sqliteVersion;

  /// Active journal mode, for example `wal` or `memory`.
  final String journalMode;

  final int pageSize;
  final int pageCount;
  final int freePages;

  /// Size of the database file in bytes, or the logical size while in memory.
  final int databaseBytes;

  final bool foreignKeysEnabled;
  final List<String> integrityErrors;
  final List<String> foreignKeyErrors;

  /// Whether a full `integrity_check` was run instead of `quick_check`.
  final bool fullCheck;

  final DateTime checkedAt;

  /// Bytes occupied by tables and indexes, excluding SQLite free pages.
  int get usedBytes {
    final usedPages = pageCount - freePages;
    return usedPages > 0 ? usedPages * pageSize : 0;
  }

  bool get isHealthy =>
      foreignKeysEnabled && integrityErrors.isEmpty && foreignKeyErrors.isEmpty;

  @override
  String toString() =>
      'StorageDiagnostics(schema $schemaVersion, $sqliteVersion, '
      '$journalMode, healthy: $isHealthy)';
}

/// Runs read-only health checks against the local database.
abstract interface class StorageDiagnosticsRepository {
  /// Fast `quick_check` used when the settings screen opens.
  Future<StorageDiagnostics> inspect();

  /// Full `integrity_check` run on explicit user request.
  Future<StorageDiagnostics> verify();
}
