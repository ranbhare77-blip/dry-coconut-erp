import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:erp_core/erp_core.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;

part 'app_database.g.dart';

/// Versioning constants shared by the database and the pre-open file guard.
abstract final class ErpDatabaseSchema {
  /// Latest schema shipped by this build.
  ///
  /// History:
  /// - 1: workspace metadata.
  /// - 2: document number sequences.
  /// - 3: users, audit trail, company, masters, trading, stock and accounting.
  static const int currentVersion = 3;

  /// ASCII `DCER`, stored in SQLite's `application_id` header field.
  static const int applicationId = 0x44434552;
}

/// Stable key/value metadata for the workspace.
@DataClassName('AppMetadataRow')
class AppMetadata extends Table {
  TextColumn get key => text()();

  TextColumn get value => text()();

  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{key};
}

/// Document numbering state per type and financial year.
@DataClassName('DocumentSequenceRow')
class DocumentSequences extends Table {
  TextColumn get documentType => text()();

  TextColumn get financialYear => text()();

  TextColumn get prefix => text()();

  IntColumn get nextNumber => integer().withDefault(const Constant(1))();

  IntColumn get width => integer().withDefault(const Constant(4))();

  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{
    documentType,
    financialYear,
  };
}

@DataClassName('UserRow')
class Users extends Table {
  TextColumn get id => text()();

  TextColumn get name => text()();

  TextColumn get role => text()();

  TextColumn get pinHash => text()();

  TextColumn get pinSalt => text()();

  BoolColumn get isActive => boolean().withDefault(const Constant(true))();

  IntColumn get failedAttempts => integer().withDefault(const Constant(0))();

  DateTimeColumn get lockedUntil => dateTime().nullable()();

  DateTimeColumn get lastLoginAt => dateTime().nullable()();

  DateTimeColumn get createdAt => dateTime()();

  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

@DataClassName('AuditLogRow')
class AuditLogs extends Table {
  IntColumn get sequence => integer().autoIncrement()();

  TextColumn get id => text()();

  DateTimeColumn get occurredAt => dateTime()();

  TextColumn get userId => text()();

  TextColumn get userName => text()();

  TextColumn get action => text()();

  TextColumn get entityType => text()();

  TextColumn get entityId => text()();

  TextColumn get summary => text()();

  TextColumn get previousHash => text()();

  TextColumn get hash => text()();

  @override
  List<Set<Column<Object>>> get uniqueKeys => <Set<Column<Object>>>[
    <Column<Object>>{id},
  ];
}

@DataClassName('CompanyProfileRow')
class CompanyProfiles extends Table {
  TextColumn get id => text()();

  TextColumn get legalName => text()();

  TextColumn get tradeName => text()();

  TextColumn get gstin => text()();

  TextColumn get pan => text()();

  TextColumn get addressLine1 => text()();

  TextColumn get addressLine2 => text()();

  TextColumn get city => text()();

  TextColumn get state => text()();

  TextColumn get stateCode => text()();

  TextColumn get pincode => text()();

  TextColumn get phone => text()();

  TextColumn get email => text()();

  TextColumn get bankName => text()();

  TextColumn get bankAccountNumber => text()();

  TextColumn get bankIfsc => text()();

  BoolColumn get allowNegativeStock =>
      boolean().withDefault(const Constant(false))();

  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

@DataClassName('PartyRow')
class Parties extends Table {
  TextColumn get id => text()();

  TextColumn get kind => text()();

  TextColumn get code => text()();

  TextColumn get name => text()();

  TextColumn get phone => text()();

  TextColumn get email => text()();

  TextColumn get gstin => text()();

  TextColumn get pan => text()();

  TextColumn get address => text()();

  TextColumn get city => text()();

  TextColumn get state => text()();

  TextColumn get stateCode => text()();

  TextColumn get pincode => text()();

  IntColumn get creditDays => integer().withDefault(const Constant(0))();

  IntColumn get openingBalancePaise =>
      integer().withDefault(const Constant(0))();

  DateTimeColumn get openingBalanceDate => dateTime()();

  BoolColumn get isActive => boolean().withDefault(const Constant(true))();

  TextColumn get notes => text().withDefault(const Constant(''))();

  DateTimeColumn get createdAt => dateTime()();

  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};

  @override
  List<Set<Column<Object>>> get uniqueKeys => <Set<Column<Object>>>[
    <Column<Object>>{kind, code},
  ];
}

@DataClassName('ProductRow')
class Products extends Table {
  TextColumn get id => text()();

  TextColumn get code => text()();

  TextColumn get name => text()();

  TextColumn get category => text()();

  TextColumn get hsnCode => text()();

  IntColumn get gstRateBasisPoints =>
      integer().withDefault(const Constant(0))();

  TextColumn get unit => text()();

  IntColumn get purchaseRatePaise => integer().withDefault(const Constant(0))();

  IntColumn get saleRatePaise => integer().withDefault(const Constant(0))();

  RealColumn get reorderKg => real().withDefault(const Constant(0))();

  RealColumn get reorderPieces => real().withDefault(const Constant(0))();

  RealColumn get reorderBags => real().withDefault(const Constant(0))();

  BoolColumn get isActive => boolean().withDefault(const Constant(true))();

  TextColumn get notes => text().withDefault(const Constant(''))();

  DateTimeColumn get createdAt => dateTime()();

  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};

  @override
  List<Set<Column<Object>>> get uniqueKeys => <Set<Column<Object>>>[
    <Column<Object>>{code},
  ];
}

@DataClassName('WarehouseRow')
class Warehouses extends Table {
  TextColumn get id => text()();

  TextColumn get code => text()();

  TextColumn get name => text()();

  TextColumn get address => text().withDefault(const Constant(''))();

  BoolColumn get isDefault => boolean().withDefault(const Constant(false))();

  BoolColumn get isActive => boolean().withDefault(const Constant(true))();

  DateTimeColumn get createdAt => dateTime()();

  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};

  @override
  List<Set<Column<Object>>> get uniqueKeys => <Set<Column<Object>>>[
    <Column<Object>>{code},
  ];
}

@DataClassName('DocumentRow')
class Documents extends Table {
  TextColumn get id => text()();

  TextColumn get type => text()();

  TextColumn get status => text()();

  TextColumn get documentNumber => text().nullable()();

  TextColumn get partyId =>
      text().references(Parties, #id, onDelete: KeyAction.restrict)();

  TextColumn get warehouseId =>
      text().references(Warehouses, #id, onDelete: KeyAction.restrict)();

  DateTimeColumn get date => dateTime()();

  DateTimeColumn get dueDate => dateTime()();

  TextColumn get referenceNumber => text().withDefault(const Constant(''))();

  TextColumn get placeOfSupplyStateCode =>
      text().withDefault(const Constant(''))();

  IntColumn get subtotalPaise => integer().withDefault(const Constant(0))();

  IntColumn get discountPaise => integer().withDefault(const Constant(0))();

  IntColumn get taxablePaise => integer().withDefault(const Constant(0))();

  IntColumn get cgstPaise => integer().withDefault(const Constant(0))();

  IntColumn get sgstPaise => integer().withDefault(const Constant(0))();

  IntColumn get igstPaise => integer().withDefault(const Constant(0))();

  IntColumn get roundOffPaise => integer().withDefault(const Constant(0))();

  IntColumn get totalPaise => integer().withDefault(const Constant(0))();

  TextColumn get notes => text().withDefault(const Constant(''))();

  TextColumn get originalDocumentId => text().nullable().references(
    Documents,
    #id,
    onDelete: KeyAction.setNull,
  )();

  TextColumn get createdById => text()();

  TextColumn get createdByName => text()();

  TextColumn get approvedById => text().nullable()();

  TextColumn get approvedByName => text().nullable()();

  DateTimeColumn get approvedAt => dateTime().nullable()();

  TextColumn get cancellationReason => text().nullable()();

  DateTimeColumn get createdAt => dateTime()();

  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};

  @override
  List<Set<Column<Object>>> get uniqueKeys => <Set<Column<Object>>>[
    <Column<Object>>{documentNumber},
  ];
}

@DataClassName('DocumentLineRow')
class DocumentLines extends Table {
  TextColumn get id => text()();

  TextColumn get documentId =>
      text().references(Documents, #id, onDelete: KeyAction.cascade)();

  IntColumn get lineNumber => integer()();

  TextColumn get productId =>
      text().references(Products, #id, onDelete: KeyAction.restrict)();

  TextColumn get description => text().withDefault(const Constant(''))();

  RealColumn get qtyKg => real().withDefault(const Constant(0))();

  RealColumn get qtyPieces => real().withDefault(const Constant(0))();

  RealColumn get qtyBags => real().withDefault(const Constant(0))();

  IntColumn get ratePaise => integer().withDefault(const Constant(0))();

  IntColumn get discountPaise => integer().withDefault(const Constant(0))();

  IntColumn get taxablePaise => integer().withDefault(const Constant(0))();

  IntColumn get gstRateBasisPoints =>
      integer().withDefault(const Constant(0))();

  IntColumn get cgstPaise => integer().withDefault(const Constant(0))();

  IntColumn get sgstPaise => integer().withDefault(const Constant(0))();

  IntColumn get igstPaise => integer().withDefault(const Constant(0))();

  IntColumn get totalPaise => integer().withDefault(const Constant(0))();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

@DataClassName('StockMovementRow')
class StockMovements extends Table {
  TextColumn get id => text()();

  DateTimeColumn get date => dateTime()();

  TextColumn get productId =>
      text().references(Products, #id, onDelete: KeyAction.restrict)();

  TextColumn get warehouseId =>
      text().references(Warehouses, #id, onDelete: KeyAction.restrict)();

  BoolColumn get increase => boolean()();

  RealColumn get qtyKg => real().withDefault(const Constant(0))();

  RealColumn get qtyPieces => real().withDefault(const Constant(0))();

  RealColumn get qtyBags => real().withDefault(const Constant(0))();

  IntColumn get valuePaise => integer().withDefault(const Constant(0))();

  TextColumn get sourceType => text()();

  TextColumn get sourceId => text().nullable()();

  TextColumn get sourceNumber => text().withDefault(const Constant(''))();

  TextColumn get notes => text().withDefault(const Constant(''))();

  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

@DataClassName('AccountRow')
class Accounts extends Table {
  TextColumn get id => text()();

  TextColumn get code => text()();

  TextColumn get name => text()();

  TextColumn get type => text()();

  BoolColumn get isSystem => boolean().withDefault(const Constant(false))();

  BoolColumn get isTreasury => boolean().withDefault(const Constant(false))();

  BoolColumn get isActive => boolean().withDefault(const Constant(true))();

  DateTimeColumn get createdAt => dateTime()();

  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};

  @override
  List<Set<Column<Object>>> get uniqueKeys => <Set<Column<Object>>>[
    <Column<Object>>{code},
  ];
}

@DataClassName('JournalEntryRow')
class JournalEntries extends Table {
  TextColumn get id => text()();

  TextColumn get voucherNumber => text()();

  DateTimeColumn get date => dateTime()();

  TextColumn get narration => text()();

  TextColumn get sourceType => text()();

  TextColumn get sourceId => text().nullable()();

  TextColumn get createdById => text()();

  TextColumn get createdByName => text()();

  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};

  @override
  List<Set<Column<Object>>> get uniqueKeys => <Set<Column<Object>>>[
    <Column<Object>>{voucherNumber},
  ];
}

@DataClassName('JournalLineRow')
class JournalLines extends Table {
  TextColumn get id => text()();

  TextColumn get journalId =>
      text().references(JournalEntries, #id, onDelete: KeyAction.cascade)();

  TextColumn get accountId =>
      text().references(Accounts, #id, onDelete: KeyAction.restrict)();

  TextColumn get partyId => text().nullable().references(
    Parties,
    #id,
    onDelete: KeyAction.restrict,
  )();

  IntColumn get debitPaise => integer().withDefault(const Constant(0))();

  IntColumn get creditPaise => integer().withDefault(const Constant(0))();

  TextColumn get notes => text().withDefault(const Constant(''))();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

@DataClassName('VoucherRow')
class Vouchers extends Table {
  TextColumn get id => text()();

  TextColumn get type => text()();

  TextColumn get status => text()();

  TextColumn get voucherNumber => text().nullable()();

  TextColumn get partyId => text().nullable().references(
    Parties,
    #id,
    onDelete: KeyAction.restrict,
  )();

  TextColumn get accountId =>
      text().references(Accounts, #id, onDelete: KeyAction.restrict)();

  TextColumn get expenseAccountId => text().nullable().references(
    Accounts,
    #id,
    onDelete: KeyAction.restrict,
  )();

  DateTimeColumn get date => dateTime()();

  IntColumn get amountPaise => integer().withDefault(const Constant(0))();

  IntColumn get gstPaise => integer().withDefault(const Constant(0))();

  TextColumn get mode => text().withDefault(const Constant('cash'))();

  TextColumn get reference => text().withDefault(const Constant(''))();

  TextColumn get category => text().withDefault(const Constant(''))();

  TextColumn get notes => text().withDefault(const Constant(''))();

  TextColumn get createdById => text()();

  TextColumn get createdByName => text()();

  TextColumn get approvedById => text().nullable()();

  TextColumn get approvedByName => text().nullable()();

  DateTimeColumn get approvedAt => dateTime().nullable()();

  TextColumn get cancellationReason => text().nullable()();

  DateTimeColumn get createdAt => dateTime()();

  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};

  @override
  List<Set<Column<Object>>> get uniqueKeys => <Set<Column<Object>>>[
    <Column<Object>>{voucherNumber},
  ];
}

@DataClassName('VoucherAllocationRow')
class VoucherAllocations extends Table {
  TextColumn get id => text()();

  TextColumn get voucherId =>
      text().references(Vouchers, #id, onDelete: KeyAction.cascade)();

  TextColumn get documentId =>
      text().references(Documents, #id, onDelete: KeyAction.cascade)();

  TextColumn get documentType => text()();

  IntColumn get amountPaise => integer()();

  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};

  @override
  List<Set<Column<Object>>> get uniqueKeys => <Set<Column<Object>>>[
    <Column<Object>>{voucherId, documentId},
  ];
}

@DataClassName('FinancialYearRow')
class FinancialYears extends Table {
  IntColumn get startYear => integer()();

  BoolColumn get isClosed => boolean().withDefault(const Constant(false))();

  DateTimeColumn get closedAt => dateTime().nullable()();

  TextColumn get closedById => text().nullable()();

  TextColumn get closedByName => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{startYear};
}

@DriftDatabase(
  tables: <Type>[
    AppMetadata,
    DocumentSequences,
    Users,
    AuditLogs,
    CompanyProfiles,
    Parties,
    Products,
    Warehouses,
    Documents,
    DocumentLines,
    StockMovements,
    Accounts,
    JournalEntries,
    JournalLines,
    Vouchers,
    VoucherAllocations,
    FinancialYears,
  ],
)
class ErpDatabase extends _$ErpDatabase {
  ErpDatabase(super.executor);

  /// Opens or creates the database file with ERP durability settings.
  factory ErpDatabase.open(File file) {
    return ErpDatabase(
      NativeDatabase.createInBackground(file, setup: _configureFile),
    );
  }

  /// In-memory database used by tests and diagnostics tools.
  factory ErpDatabase.memory() {
    return ErpDatabase(NativeDatabase.memory(setup: _configureMemory));
  }

  @override
  int get schemaVersion => ErpDatabaseSchema.currentVersion;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (Migrator migrator) async {
      await migrator.createAll();
      await _createIndexes();
    },
    onUpgrade: (Migrator migrator, int from, int to) async {
      if (from < 2) {
        await migrator.createTable(documentSequences);
      }
      if (from < 3) {
        await migrator.createTable(users);
        await migrator.createTable(auditLogs);
        await migrator.createTable(companyProfiles);
        await migrator.createTable(parties);
        await migrator.createTable(products);
        await migrator.createTable(warehouses);
        await migrator.createTable(documents);
        await migrator.createTable(documentLines);
        await migrator.createTable(stockMovements);
        await migrator.createTable(accounts);
        await migrator.createTable(journalEntries);
        await migrator.createTable(journalLines);
        await migrator.createTable(vouchers);
        await migrator.createTable(voucherAllocations);
        await migrator.createTable(financialYears);
        await _createIndexes();
      }

      if (from >= to) {
        return;
      }

      final seconds = DateTime.now().toUtc().millisecondsSinceEpoch ~/ 1000;
      final migratedAt = DateTime.now().toUtc().toIso8601String();
      await customStatement(
        'INSERT OR REPLACE INTO app_metadata (key, value, updated_at) '
        'VALUES (?, ?, ?)',
        <Object?>['database.last_migration_from', '$from', seconds],
      );
      await customStatement(
        'INSERT OR REPLACE INTO app_metadata (key, value, updated_at) '
        'VALUES (?, ?, ?)',
        <Object?>['database.last_migration_to', '$to', seconds],
      );
      await customStatement(
        'INSERT OR REPLACE INTO app_metadata (key, value, updated_at) '
        'VALUES (?, ?, ?)',
        <Object?>['database.last_migration_at', migratedAt, seconds],
      );
    },
    beforeOpen: (OpeningDetails details) async {
      // The setup callback enables foreign keys too. Re-applying here protects
      // callers that supply an executor without the ERP setup function.
      await customStatement('PRAGMA foreign_keys = ON');

      final version = await _pragmaInt('user_version');
      if (version > ErpDatabaseSchema.currentVersion) {
        throw const StorageFailure(
          'This workspace was created by a newer version of Dry Coconut ERP. '
          'Update the app before opening it.',
          code: 'storage_schema_too_new',
        );
      }

      final applicationId = await _pragmaInt('application_id');
      if (applicationId == 0) {
        await customStatement(
          'PRAGMA application_id = ${ErpDatabaseSchema.applicationId}',
        );
      } else if (applicationId != ErpDatabaseSchema.applicationId) {
        throw const StorageFailure(
          'This file is not a Dry Coconut ERP database.',
          code: 'storage_not_erp_database',
        );
      }
    },
  );

  Future<void> _createIndexes() async {
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_documents_type_date '
      'ON documents (type, date)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_documents_party '
      'ON documents (party_id, status)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_document_lines_document '
      'ON document_lines (document_id)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_stock_product_warehouse '
      'ON stock_movements (product_id, warehouse_id, date)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_journal_lines_account '
      'ON journal_lines (account_id)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_vouchers_type_date '
      'ON vouchers (type, date)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_allocations_document '
      'ON voucher_allocations (document_id)',
    );
  }

  Future<int> _pragmaInt(String pragma) async {
    final row = await customSelect('PRAGMA $pragma').getSingle();
    return row.read<int>(pragma);
  }
}

void _configureFile(sqlite.Database database) {
  database.execute('PRAGMA foreign_keys = ON');
  database.execute('PRAGMA journal_mode = WAL');
  // FULL keeps committed accounting writes durable across power loss.
  database.execute('PRAGMA synchronous = FULL');
  database.execute('PRAGMA busy_timeout = 5000');
}

void _configureMemory(sqlite.Database database) {
  database.execute('PRAGMA foreign_keys = ON');
  database.execute('PRAGMA busy_timeout = 5000');
}
