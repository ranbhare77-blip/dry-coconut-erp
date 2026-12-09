import 'package:erp_core/erp_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Overridden during bootstrap with the SQLite-backed repository.
///
/// Tests override it with an in-memory fake so widgets never touch the disk.
final erpRepositoryProvider = Provider<ErpRepository>((ref) {
  throw UnimplementedError(
    'erpRepositoryProvider must be overridden during bootstrap.',
  );
});
