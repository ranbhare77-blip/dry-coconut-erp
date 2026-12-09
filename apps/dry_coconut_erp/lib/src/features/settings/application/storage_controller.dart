import 'package:erp_core/erp_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Overridden during bootstrap with the identity loaded from SQLite.
final workspaceMetadataProvider = Provider<WorkspaceMetadata>((ref) {
  throw UnimplementedError(
    'workspaceMetadataProvider must be overridden during bootstrap.',
  );
});

/// Overridden during bootstrap with the SQLite-backed implementation.
final storageDiagnosticsRepositoryProvider =
    Provider<StorageDiagnosticsRepository>((ref) {
      throw UnimplementedError(
        'storageDiagnosticsRepositoryProvider must be overridden during '
        'bootstrap.',
      );
    });

final storageDiagnosticsControllerProvider =
    AsyncNotifierProvider<StorageDiagnosticsController, StorageDiagnostics>(
      StorageDiagnosticsController.new,
    );

/// Loads a fast health check and runs a full check on demand.
final class StorageDiagnosticsController
    extends AsyncNotifier<StorageDiagnostics> {
  @override
  Future<StorageDiagnostics> build() {
    return ref.watch(storageDiagnosticsRepositoryProvider).inspect();
  }

  Future<void> refresh() async {
    final repository = ref.read(storageDiagnosticsRepositoryProvider);
    state = const AsyncLoading<StorageDiagnostics>().copyWithPrevious(state);
    state = await AsyncValue.guard(repository.inspect);
  }

  Future<void> verify() async {
    final repository = ref.read(storageDiagnosticsRepositoryProvider);
    state = const AsyncLoading<StorageDiagnostics>().copyWithPrevious(state);
    state = await AsyncValue.guard(repository.verify);
  }
}
