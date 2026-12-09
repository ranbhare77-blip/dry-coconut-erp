import 'package:erp_core/erp_core.dart';

import '../database/app_database.dart';
import '../support/uuid.dart';

/// Stores workspace identity in the shared metadata table.
final class DriftWorkspaceMetadataRepository
    implements WorkspaceMetadataRepository {
  DriftWorkspaceMetadataRepository(
    this._database, {
    String Function()? idGenerator,
    DateTime Function()? clock,
  }) : _idGenerator = idGenerator ?? generateInstallationId,
       _clock = clock ?? DateTime.now;

  static const String installationIdKey = 'workspace.installation_id';
  static const String createdAtKey = 'workspace.created_at';
  static const String lastOpenedAtKey = 'workspace.last_opened_at';

  static const List<String> _keys = <String>[
    installationIdKey,
    createdAtKey,
    lastOpenedAtKey,
  ];

  final ErpDatabase _database;
  final String Function() _idGenerator;
  final DateTime Function() _clock;

  @override
  Future<WorkspaceMetadata> loadOrCreate({DateTime? openedAt}) async {
    final now = (openedAt ?? _clock()).toUtc();

    try {
      return await _database.transaction(() async {
        final rows = await (_database.select(
          _database.appMetadata,
        )..where((table) => table.key.isIn(_keys))).get();
        final values = <String, String>{
          for (final row in rows) row.key: row.value,
        };

        final installationId = values[installationIdKey];
        if (installationId != null && installationId.isEmpty) {
          throw const StorageFailure(
            'The workspace identity is empty.',
            code: 'storage_metadata_corrupt',
          );
        }

        final resolvedId = installationId ?? _idGenerator();
        final createdAt = _parseTimestamp(values[createdAtKey]) ?? now;
        final lastOpenedAt = now;

        await _write(installationIdKey, resolvedId, now);
        await _write(createdAtKey, createdAt.toIso8601String(), now);
        await _write(lastOpenedAtKey, lastOpenedAt.toIso8601String(), now);

        return WorkspaceMetadata(
          installationId: resolvedId,
          createdAt: createdAt,
          lastOpenedAt: lastOpenedAt,
        );
      });
    } on StorageFailure {
      rethrow;
    } on Object catch (error) {
      throw StorageFailure(
        'Workspace details could not be read from the local database.',
        code: 'storage_metadata_failed',
        cause: error,
      );
    }
  }

  Future<void> _write(String key, String value, DateTime now) {
    return _database
        .into(_database.appMetadata)
        .insertOnConflictUpdate(
          AppMetadataCompanion.insert(key: key, value: value, updatedAt: now),
        );
  }

  DateTime? _parseTimestamp(String? value) {
    if (value == null) {
      return null;
    }
    final parsed = DateTime.tryParse(value);
    if (parsed == null) {
      throw StorageFailure(
        'A workspace timestamp in the local database is invalid.',
        code: 'storage_metadata_corrupt',
        cause: value,
      );
    }
    return parsed.toUtc();
  }
}
