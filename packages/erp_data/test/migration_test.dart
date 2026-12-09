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

  test(
    'upgrades schema 1 to the current schema without losing metadata',
    () async {
      await writeVersionOneDatabase(
        harness.databaseFile,
        metadata: <String, String>{
          'workspace.installation_id': 'legacy-installation',
          'custom.retained': 'keep-me',
        },
      );

      final preparation = await DatabaseFileGuard(
        clock: () => DateTime.utc(2026, 6, 1, 12),
      ).prepare(harness.databaseFile);
      expect(preparation.action, DatabaseFileAction.upgrade);
      expect(preparation.backupPath, isNotNull);

      final database = ErpDatabase.open(harness.databaseFile);
      addTearDown(database.close);
      await database.customSelect('PRAGMA user_version').getSingle();

      final metadata =
          await (database.select(database.appMetadata)..where(
                (table) => table.key.isIn(<String>[
                  'workspace.installation_id',
                  'custom.retained',
                  'database.last_migration_from',
                  'database.last_migration_to',
                ]),
              ))
              .get();
      final values = <String, String>{
        for (final row in metadata) row.key: row.value,
      };

      expect(values['workspace.installation_id'], 'legacy-installation');
      expect(values['custom.retained'], 'keep-me');
      expect(values['database.last_migration_from'], '1');
      expect(
        values['database.last_migration_to'],
        '${ErpDatabaseSchema.currentVersion}',
      );

      final tables = await database
          .customSelect("SELECT name FROM sqlite_master WHERE type = 'table'")
          .get();
      expect(
        tables.map((row) => row.read<String>('name')),
        containsAll(<String>['app_metadata', 'document_sequences']),
      );

      final userVersion = await database
          .customSelect('PRAGMA user_version')
          .getSingle();
      expect(
        userVersion.read<int>('user_version'),
        ErpDatabaseSchema.currentVersion,
      );
      final applicationId = await database
          .customSelect('PRAGMA application_id')
          .getSingle();
      expect(
        applicationId.read<int>('application_id'),
        ErpDatabaseSchema.applicationId,
      );

      final backup = File(preparation.backupPath!);
      final raw = sqlite.sqlite3.open(
        backup.path,
        mode: sqlite.OpenMode.readOnly,
      );
      try {
        expect(raw.select('PRAGMA user_version').first['user_version'], 1);
        expect(
          raw.select('SELECT value FROM app_metadata WHERE key = ?', <Object?>[
            'custom.retained',
          ]).first['value'],
          'keep-me',
        );
      } finally {
        raw.dispose();
      }
    },
  );

  test('reopening preserves workspace identity and sequences', () async {
    final first = await harness.open();
    final createdAt = DateTime.utc(2026, 6, 1, 9);
    final metadataRepository = DriftWorkspaceMetadataRepository(
      first,
      idGenerator: () => '11111111-2222-4333-8444-555555555555',
      clock: () => createdAt,
    );
    final metadata = await metadataRepository.loadOrCreate();
    expect(metadata.installationId, isNotNull);

    final sequenceRepository = DriftDocumentSequenceRepository(first);
    final issued = await sequenceRepository.allocate(
      kind: DocumentKind.sale,
      financialYear: FinancialYear(2026),
      prefix: 'SAL/',
      width: 4,
      now: createdAt,
    );
    expect(issued.number, 'SAL/0001');

    final databaseFile = harness.databaseFile;
    await first.close();

    final second = ErpDatabase.open(databaseFile);
    addTearDown(second.close);
    final reopenedMetadata = await DriftWorkspaceMetadataRepository(
      second,
      idGenerator: () => throw StateError('identity must be preserved'),
      clock: () => DateTime.utc(2026, 6, 2, 10),
    ).loadOrCreate();
    expect(reopenedMetadata.installationId, metadata.installationId);
    expect(reopenedMetadata.createdAt, createdAt);
    expect(reopenedMetadata.lastOpenedAt, DateTime.utc(2026, 6, 2, 10));

    final reopenedSequences = DriftDocumentSequenceRepository(second);
    final stored = await reopenedSequences.read(
      kind: DocumentKind.sale,
      financialYear: FinancialYear(2026),
    );
    expect(stored, isNotNull);
    expect(stored!.nextNumber, 2);

    final secondNumber = await reopenedSequences.allocate(
      kind: DocumentKind.sale,
      financialYear: FinancialYear(2026),
      prefix: 'IGNORED/',
      width: 8,
      now: DateTime.utc(2026, 6, 2, 10),
    );
    expect(secondNumber.number, 'SAL/0002');
  });
}
