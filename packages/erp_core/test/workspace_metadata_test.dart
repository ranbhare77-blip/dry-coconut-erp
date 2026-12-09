import 'package:erp_core/erp_core.dart';
import 'package:test/test.dart';

void main() {
  test('copyWith only changes the open timestamp', () {
    final created = DateTime.utc(2026, 4, 1, 9);
    final opened = DateTime.utc(2026, 6, 1, 10);
    final metadata = WorkspaceMetadata(
      installationId: '8b6f5b5e-4d7e-4c1b-9a45-2d2f0b6a1c33',
      createdAt: created,
      lastOpenedAt: created,
    );

    final updated = metadata.copyWith(lastOpenedAt: opened);
    expect(updated.installationId, metadata.installationId);
    expect(updated.createdAt, created);
    expect(updated.lastOpenedAt, opened);
    expect(updated, isNot(metadata));
  });

  test('compares identity and timestamps', () {
    final created = DateTime.utc(2026, 4, 1, 9);
    final first = WorkspaceMetadata(
      installationId: 'installation',
      createdAt: created,
      lastOpenedAt: created,
    );
    final second = WorkspaceMetadata(
      installationId: 'installation',
      createdAt: created,
      lastOpenedAt: created,
    );

    expect(first, second);
    expect(first.hashCode, second.hashCode);
    expect(first.toString(), contains('installation'));
  });
}
