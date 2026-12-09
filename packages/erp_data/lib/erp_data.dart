/// SQLite persistence for the Dry Coconut Trading ERP.
///
/// The application composes these implementations during bootstrap and exposes
/// only the `erp_core` repository contracts to feature code.
library;

export 'src/database/app_database.dart';
export 'src/database/database_file_guard.dart';
export 'src/repositories/drift_document_sequence_repository.dart';
export 'src/repositories/drift_erp_repository.dart';
export 'src/repositories/drift_storage_diagnostics_repository.dart';
export 'src/repositories/drift_workspace_metadata_repository.dart';
