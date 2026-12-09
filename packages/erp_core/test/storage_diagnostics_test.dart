import 'package:erp_core/erp_core.dart';
import 'package:test/test.dart';

void main() {
  StorageDiagnostics diagnostics({
    bool foreignKeysEnabled = true,
    List<String> integrityErrors = const <String>[],
    List<String> foreignKeyErrors = const <String>[],
  }) {
    return StorageDiagnostics(
      schemaVersion: 2,
      sqliteVersion: '3.50.0',
      journalMode: 'wal',
      pageSize: 4096,
      pageCount: 10,
      freePages: 2,
      databaseBytes: 40960,
      foreignKeysEnabled: foreignKeysEnabled,
      integrityErrors: integrityErrors,
      foreignKeyErrors: foreignKeyErrors,
      fullCheck: false,
      checkedAt: DateTime.utc(2026, 6, 1),
    );
  }

  test(
    'reports healthy only when foreign keys are on and checks are clean',
    () {
      expect(diagnostics().isHealthy, isTrue);
      expect(diagnostics(foreignKeysEnabled: false).isHealthy, isFalse);
      expect(
        diagnostics(integrityErrors: <String>['corrupt page']).isHealthy,
        isFalse,
      );
      expect(
        diagnostics(foreignKeyErrors: <String>['child -> parent']).isHealthy,
        isFalse,
      );
    },
  );

  test('computes used bytes from page counts without going negative', () {
    expect(diagnostics().usedBytes, 8 * 4096);

    final free = StorageDiagnostics(
      schemaVersion: 2,
      sqliteVersion: '3.50.0',
      journalMode: 'wal',
      pageSize: 4096,
      pageCount: 0,
      freePages: 4,
      databaseBytes: 0,
      foreignKeysEnabled: true,
      integrityErrors: const <String>[],
      foreignKeyErrors: const <String>[],
      fullCheck: false,
      checkedAt: DateTime.utc(2026, 6, 1),
    );
    expect(free.usedBytes, 0);
  });
}
