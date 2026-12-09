import 'package:erp_core/erp_core.dart';
import 'package:erp_data/erp_data.dart';
import 'package:test/test.dart';

void main() {
  late ErpDatabase database;

  setUp(() {
    database = ErpDatabase.memory();
  });

  tearDown(() async {
    await database.close();
  });

  test('creates a stable workspace identity on first load', () async {
    final openedAt = DateTime.utc(2026, 6, 1, 10);
    final repository = DriftWorkspaceMetadataRepository(
      database,
      idGenerator: () => '8b6f5b5e-4d7e-4c1b-9a45-2d2f0b6a1c33',
      clock: () => openedAt,
    );

    final metadata = await repository.loadOrCreate();

    expect(metadata.installationId, '8b6f5b5e-4d7e-4c1b-9a45-2d2f0b6a1c33');
    expect(metadata.createdAt, openedAt);
    expect(metadata.lastOpenedAt, openedAt);
  });

  test('preserves identity and creation time on later opens', () async {
    var now = DateTime.utc(2026, 6, 1, 10);
    var generated = 0;
    final repository = DriftWorkspaceMetadataRepository(
      database,
      idGenerator: () {
        generated++;
        return 'generated-$generated';
      },
      clock: () => now,
    );

    final first = await repository.loadOrCreate();
    now = DateTime.utc(2026, 6, 2, 11);
    final second = await repository.loadOrCreate();

    expect(generated, 1);
    expect(second.installationId, first.installationId);
    expect(second.createdAt, first.createdAt);
    expect(second.lastOpenedAt, now);
  });

  test('generates a version 4 installation identifier', () async {
    final repository = DriftWorkspaceMetadataRepository(database);
    final metadata = await repository.loadOrCreate();

    expect(
      metadata.installationId,
      matches(
        RegExp(
          r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-'
          r'[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
        ),
      ),
    );
  });

  test(
    'rejects a corrupt timestamp instead of silently replacing it',
    () async {
      await database
          .into(database.appMetadata)
          .insert(
            AppMetadataCompanion.insert(
              key: DriftWorkspaceMetadataRepository.createdAtKey,
              value: 'not-a-timestamp',
              updatedAt: DateTime.utc(2026, 6, 1),
            ),
          );
      final repository = DriftWorkspaceMetadataRepository(database);

      await expectLater(
        repository.loadOrCreate(),
        throwsA(
          isA<StorageFailure>().having(
            (failure) => failure.code,
            'code',
            'storage_metadata_corrupt',
          ),
        ),
      );
    },
  );
}
