import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart';
import 'package:erp_core/erp_core.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;

import '../database/app_database.dart';
import '../support/pin_hasher.dart';
import '../support/uuid.dart';

part 'drift_erp_repository_core.dart';
part 'drift_erp_repository_documents.dart';
part 'drift_erp_repository_finance.dart';
part 'drift_erp_repository_identity.dart';
part 'drift_erp_repository_masters.dart';
part 'drift_erp_repository_reports.dart';

/// SQLite implementation of the complete local ERP.
///
/// The mixins keep identity, masters, documents, finance and reporting code
/// separate while sharing one transaction-aware core.
final class DriftErpRepository extends _RepositoryCore
    with
        _IdentityRepository,
        _MastersRepository,
        _DocumentsRepository,
        _FinanceRepository,
        _ReportsRepository
    implements ErpRepository {
  DriftErpRepository(super.database, {super.databaseFile, super.clock});
}
