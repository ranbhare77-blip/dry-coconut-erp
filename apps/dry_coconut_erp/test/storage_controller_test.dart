import 'package:dry_coconut_erp/src/features/settings/application/storage_controller.dart';
import 'package:erp_core/erp_core.dart';
import 'package:erp_data/erp_data.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_helpers.dart';

void main() {
  test('loads a quick check and upgrades to a full verification', () async {
    final repository = FakeStorageDiagnosticsRepository();
    final container = ProviderContainer(
      overrides: <Override>[
        storageDiagnosticsRepositoryProvider.overrideWithValue(repository),
      ],
    );
    addTearDown(container.dispose);

    final initial = await container.read(
      storageDiagnosticsControllerProvider.future,
    );
    expect(initial.fullCheck, isFalse);
    expect(repository.inspectCalls, 1);

    await container
        .read(storageDiagnosticsControllerProvider.notifier)
        .verify();

    final verified = container
        .read(storageDiagnosticsControllerProvider)
        .requireValue;
    expect(verified.fullCheck, isTrue);
    expect(repository.verifyCalls, 1);
  });

  test('surfaces a failed inspection and recovers on refresh', () async {
    final repository = FakeStorageDiagnosticsRepository(
      inspectionError: const StorageFailure(
        'disk unavailable',
        code: 'storage_unavailable',
      ),
    );
    final container = ProviderContainer(
      overrides: <Override>[
        storageDiagnosticsRepositoryProvider.overrideWithValue(repository),
      ],
    );
    addTearDown(container.dispose);

    await expectLater(
      container.read(storageDiagnosticsControllerProvider.future),
      throwsA(isA<StorageFailure>()),
    );
    expect(
      container.read(storageDiagnosticsControllerProvider).hasError,
      isTrue,
    );

    await container
        .read(storageDiagnosticsControllerProvider.notifier)
        .refresh();
    expect(
      container.read(storageDiagnosticsControllerProvider).hasError,
      isTrue,
    );
    expect(repository.inspectCalls, 2);
  });

  test('real in-memory database backs the diagnostics controller', () async {
    final database = ErpDatabase.memory();
    addTearDown(database.close);
    final container = ProviderContainer(
      overrides: <Override>[
        storageDiagnosticsRepositoryProvider.overrideWithValue(
          DriftStorageDiagnosticsRepository(
            database,
            clock: () => DateTime.utc(2026, 6, 1, 12),
          ),
        ),
      ],
    );
    addTearDown(container.dispose);

    final diagnostics = await container.read(
      storageDiagnosticsControllerProvider.future,
    );

    expect(diagnostics.schemaVersion, ErpDatabaseSchema.currentVersion);
    expect(diagnostics.isHealthy, isTrue);
    expect(diagnostics.journalMode, 'memory');
  });
}
