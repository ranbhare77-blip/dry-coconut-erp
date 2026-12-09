part of 'drift_erp_repository.dart';

/// System account ids are deterministic so posting code never guesses.
abstract final class _Acc {
  static const String cash = 'acc-1000';
  static const String bank = 'acc-1010';
  static const String receivable = 'acc-1100';
  static const String inputCgst = 'acc-1200';
  static const String inputSgst = 'acc-1210';
  static const String inputIgst = 'acc-1220';
  static const String inventory = 'acc-1300';
  static const String payable = 'acc-2000';
  static const String outputCgst = 'acc-2100';
  static const String outputSgst = 'acc-2110';
  static const String outputIgst = 'acc-2120';
  static const String openingEquity = 'acc-3000';
  static const String capital = 'acc-3100';
  static const String sales = 'acc-4000';
  static const String salesReturns = 'acc-4010';
  static const String cogs = 'acc-5000';
  static const String stockAdjustment = 'acc-5010';
  static const String directExpenses = 'acc-5020';
  static const String salaries = 'acc-5100';
  static const String rent = 'acc-5110';
  static const String electricity = 'acc-5120';
  static const String transport = 'acc-5130';
  static const String otherExpenses = 'acc-5190';
  static const String roundOff = 'acc-5900';
}

const List<String> _systemAccountCodes = <String>[
  '1000',
  '1010',
  '1100',
  '1200',
  '1210',
  '1220',
  '1300',
  '2000',
  '2100',
  '2110',
  '2120',
  '3000',
  '3100',
  '4000',
  '4010',
  '5000',
  '5010',
  '5020',
  '5100',
  '5110',
  '5120',
  '5130',
  '5190',
  '5900',
];

const Map<String, String> _documentPrefixes = <String, String>{
  'purchase': 'PUR/',
  'purchase_return': 'PRT/',
  'sale': 'SAL/',
  'sale_return': 'SRT/',
  'receipt': 'RCP/',
  'payment': 'PAY/',
  'expense': 'EXP/',
  'journal': 'JRN/',
};

class _JournalInput {
  const _JournalInput({
    required this.accountId,
    required this.debitPaise,
    required this.creditPaise,
    this.partyId,
    this.notes = '',
  });

  final String accountId;
  final int debitPaise;
  final int creditPaise;
  final String? partyId;
  final String notes;
}

class _StockPosition {
  const _StockPosition({
    required this.qtyKg,
    required this.qtyPieces,
    required this.qtyBags,
    required this.valuePaise,
    required this.primaryQty,
    required this.primaryValuePaise,
  });

  final double qtyKg;
  final double qtyPieces;
  final double qtyBags;
  final int valuePaise;
  final double primaryQty;
  final int primaryValuePaise;

  int get averageCostPaise =>
      primaryQty <= 0 ? 0 : (primaryValuePaise / primaryQty).round();
}

/// Shared state and primitives used by the repository mixins.
abstract class _RepositoryCore implements ErpRepository {
  _RepositoryCore(
    ErpDatabase database, {
    this.databaseFile,
    DateTime Function()? clock,
  }) : _database = database,
       _clock = clock ?? DateTime.now;

  final ErpDatabase _database;
  final File? databaseFile;
  final DateTime Function() _clock;

  DateTime get _now => _clock().toUtc();

  // Streams ------------------------------------------------------------------

  Stream<List<T>> _watch<T>(Future<List<T>> Function() load) async* {
    yield await load();
    await for (final _ in _database.tableUpdates(
      TableUpdateQuery.onAllTables(_database.allTables),
    )) {
      yield await load();
    }
  }

  // Validation ---------------------------------------------------------------

  void _require(AppUser actor, AppPermission permission) {
    if (!actor.isActive) {
      throw const UnauthorizedFailure(
        'This user account is disabled.',
        code: 'user_inactive',
      );
    }
    if (!roleCan(actor.role, permission)) {
      throw UnauthorizedFailure(
        '${actor.name} does not have permission for this action.',
        code: 'permission_denied',
      );
    }
  }

  String _requireText(String value, String label, {int maxLength = 200}) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      throw ValidationFailure('$label is required.');
    }
    if (trimmed.length > maxLength) {
      throw ValidationFailure('$label is too long.');
    }
    return trimmed;
  }

  String _optionalText(String value, {int maxLength = 500}) {
    final trimmed = value.trim();
    if (trimmed.length > maxLength) {
      throw const ValidationFailure('A text value is too long.');
    }
    return trimmed;
  }

  void _validatePin(String pin) {
    if (!RegExp(r'^\d{4,8}$').hasMatch(pin)) {
      throw const ValidationFailure(
        'The PIN must contain 4 to 8 digits.',
        code: 'invalid_pin',
      );
    }
  }

  void _validateMoney(int paise, String label) {
    if (paise < 0) {
      throw ValidationFailure('$label cannot be negative.');
    }
  }

  void _validateQuantity(double value, String label) {
    if (value < 0 || value.isNaN || value.isInfinite) {
      throw ValidationFailure('$label is not a valid quantity.');
    }
  }

  String _newId() => generateInstallationId().replaceAll('-', '');

  Future<CompanyProfile> _companyOrThrow() async {
    final company = await loadCompany();
    if (company == null || !company.isConfigured) {
      throw const ValidationFailure(
        'Complete the company profile before entering transactions.',
        code: 'company_not_configured',
      );
    }
    return company;
  }

  Future<void> _assertFinancialYearOpen(DateTime date) async {
    final year = FinancialYear.forDate(date);
    final row =
        await (_database.select(_database.financialYears)
              ..where((table) => table.startYear.equals(year.startYear)))
            .getSingleOrNull();
    if (row != null && row.isClosed) {
      throw ValidationFailure(
        'Financial year ${year.label} is closed for posting.',
        code: 'financial_year_closed',
      );
    }
  }

  // Audit trail --------------------------------------------------------------

  Future<void> _audit({
    required String userId,
    required String userName,
    required String action,
    required String entityType,
    required String entityId,
    required String summary,
  }) async {
    final now = _now;
    final last =
        await (_database.select(_database.auditLogs)
              ..orderBy(<OrderClauseGenerator<$AuditLogsTable>>[
                (table) => OrderingTerm.desc(table.sequence),
              ])
              ..limit(1))
            .getSingleOrNull();
    final previousHash = last?.hash ?? 'GENESIS';
    final id = _newId();
    final payload = <String>[
      previousHash,
      id,
      now.toIso8601String(),
      userId,
      userName,
      action,
      entityType,
      entityId,
      summary,
    ].join('\u001f');
    await _database
        .into(_database.auditLogs)
        .insert(
          AuditLogsCompanion.insert(
            id: id,
            occurredAt: now,
            userId: userId,
            userName: userName,
            action: action,
            entityType: entityType,
            entityId: entityId,
            summary: summary,
            previousHash: previousHash,
            hash: _sha256(payload),
          ),
        );
  }

  String _sha256(String value) => sha256.convert(utf8.encode(value)).toString();

  // Document numbering -------------------------------------------------------

  Future<String> _allocateNumber(
    DocumentKind kind,
    DateTime date, {
    String? prefix,
  }) async {
    final financialYear = FinancialYear.forDate(date);
    final resolvedPrefix = prefix ?? _documentPrefixes[kind.code] ?? 'DOC/';
    await _database
        .into(_database.documentSequences)
        .insert(
          DocumentSequencesCompanion.insert(
            documentType: kind.code,
            financialYear: financialYear.label,
            prefix: resolvedPrefix,
            updatedAt: _now,
          ),
          mode: InsertMode.insertOrIgnore,
        );
    final row = await _database
        .customSelect(
          'UPDATE document_sequences '
          'SET next_number = next_number + 1, updated_at = ? '
          'WHERE document_type = ? AND financial_year = ? '
          'RETURNING prefix, width, next_number - 1 AS allocated_number',
          variables: <Variable<Object>>[
            Variable.withDateTime(_now),
            Variable.withString(kind.code),
            Variable.withString(financialYear.label),
          ],
        )
        .getSingle();
    final number = row.read<int>('allocated_number');
    final width = row.read<int>('width');
    return '${row.read<String>('prefix')}'
        '${number.toString().padLeft(width, '0')}';
  }

  Future<String> _previewNumber(
    DocumentKind kind,
    DateTime date, {
    String? prefix,
  }) async {
    final financialYear = FinancialYear.forDate(date);
    final resolvedPrefix = prefix ?? _documentPrefixes[kind.code] ?? 'DOC/';
    final row =
        await (_database.select(_database.documentSequences)..where(
              (table) =>
                  table.documentType.equals(kind.code) &
                  table.financialYear.equals(financialYear.label),
            ))
            .getSingleOrNull();
    final next = row?.nextNumber ?? 1;
    final width = row?.width ?? 4;
    final actualPrefix = row?.prefix ?? resolvedPrefix;
    return '$actualPrefix${next.toString().padLeft(width, '0')}';
  }

  // Posting primitives -------------------------------------------------------

  Future<String> _postJournal({
    required DateTime date,
    required String narration,
    required String sourceType,
    String? sourceId,
    required String createdById,
    required String createdByName,
    required List<_JournalInput> lines,
  }) async {
    final debit = lines.fold(0, (total, line) => total + line.debitPaise);
    final credit = lines.fold(0, (total, line) => total + line.creditPaise);
    if (debit != credit) {
      throw const StorageFailure(
        'Refusing to post an unbalanced journal entry.',
        code: 'journal_unbalanced',
      );
    }
    if (debit <= 0) {
      throw const ValidationFailure('A journal entry needs a value.');
    }
    final number = await _allocateNumber(DocumentKind.journal, date);
    final journalId = _newId();
    await _database
        .into(_database.journalEntries)
        .insert(
          JournalEntriesCompanion.insert(
            id: journalId,
            voucherNumber: number,
            date: date,
            narration: narration,
            sourceType: sourceType,
            sourceId: Value<String?>(sourceId),
            createdById: createdById,
            createdByName: createdByName,
            createdAt: _now,
          ),
        );
    for (final line in lines) {
      if (line.debitPaise == 0 && line.creditPaise == 0) {
        continue;
      }
      await _database
          .into(_database.journalLines)
          .insert(
            JournalLinesCompanion.insert(
              id: _newId(),
              journalId: journalId,
              accountId: line.accountId,
              partyId: Value<String?>(line.partyId),
              debitPaise: Value<int>(line.debitPaise),
              creditPaise: Value<int>(line.creditPaise),
              notes: Value<String>(line.notes),
            ),
          );
    }
    return number;
  }

  Future<void> _postStock({
    required DateTime date,
    required String productId,
    required String warehouseId,
    required bool increase,
    required double qtyKg,
    required double qtyPieces,
    required double qtyBags,
    required int valuePaise,
    required String sourceType,
    String? sourceId,
    required String sourceNumber,
    String notes = '',
  }) async {
    await _database
        .into(_database.stockMovements)
        .insert(
          StockMovementsCompanion.insert(
            id: _newId(),
            date: date,
            productId: productId,
            warehouseId: warehouseId,
            increase: increase,
            qtyKg: Value<double>(qtyKg),
            qtyPieces: Value<double>(qtyPieces),
            qtyBags: Value<double>(qtyBags),
            valuePaise: Value<int>(valuePaise),
            sourceType: sourceType,
            sourceId: Value<String?>(sourceId),
            sourceNumber: Value<String>(sourceNumber),
            notes: Value<String>(notes),
            createdAt: _now,
          ),
        );
  }

  Future<_StockPosition> _stockPosition(
    String productId,
    String warehouseId,
    StockUnit unit,
  ) async {
    final row = await _database
        .customSelect(
          'SELECT '
          'COALESCE(SUM(CASE WHEN increase THEN qty_kg ELSE -qty_kg END), 0) '
          'AS qty_kg, '
          'COALESCE(SUM(CASE WHEN increase THEN qty_pieces ELSE -qty_pieces END), 0) '
          'AS qty_pieces, '
          'COALESCE(SUM(CASE WHEN increase THEN qty_bags ELSE -qty_bags END), 0) '
          'AS qty_bags, '
          'COALESCE(SUM(CASE WHEN increase THEN value_paise ELSE -value_paise END), 0) '
          'AS value_paise, '
          'COALESCE(SUM(CASE WHEN increase THEN '
          '${switch (unit) {
            StockUnit.kg => 'qty_kg',
            StockUnit.pieces => 'qty_pieces',
            StockUnit.bags => 'qty_bags',
          }} ELSE -${switch (unit) {
            StockUnit.kg => 'qty_kg',
            StockUnit.pieces => 'qty_pieces',
            StockUnit.bags => 'qty_bags',
          }} END), 0) AS primary_qty, '
          'COALESCE(SUM(CASE WHEN increase THEN value_paise ELSE -value_paise END), 0) '
          'AS primary_value_paise '
          'FROM stock_movements '
          'WHERE product_id = ? AND warehouse_id = ?',
          variables: <Variable<Object>>[
            Variable.withString(productId),
            Variable.withString(warehouseId),
          ],
        )
        .getSingle();
    return _StockPosition(
      qtyKg: row.read<double>('qty_kg'),
      qtyPieces: row.read<double>('qty_pieces'),
      qtyBags: row.read<double>('qty_bags'),
      valuePaise: row.read<int>('value_paise'),
      primaryQty: row.read<double>('primary_qty'),
      primaryValuePaise: row.read<int>('primary_value_paise'),
    );
  }

  Future<void> _assertStockAvailable({
    required String productId,
    required String warehouseId,
    required Product product,
    required bool allowNegative,
    required double qtyKg,
    required double qtyPieces,
    required double qtyBags,
  }) async {
    if (allowNegative) {
      return;
    }
    final position = await _stockPosition(productId, warehouseId, product.unit);
    if (position.qtyKg + 0.000001 < qtyKg ||
        position.qtyPieces + 0.000001 < qtyPieces ||
        position.qtyBags + 0.000001 < qtyBags) {
      throw ValidationFailure(
        'Stock for ${product.name} is not sufficient in this warehouse.',
        code: 'insufficient_stock',
      );
    }
  }

  // Mapping ------------------------------------------------------------------

  AppUser _mapUser(UserRow row) {
    return AppUser(
      id: row.id,
      name: row.name,
      role: AppRole.values.firstWhere(
        (role) => role.name == row.role,
        orElse: () => AppRole.staff,
      ),
      isActive: row.isActive,
      createdAt: row.createdAt.toUtc(),
      updatedAt: row.updatedAt.toUtc(),
      lastLoginAt: row.lastLoginAt?.toUtc(),
    );
  }

  AuditEntry _mapAudit(AuditLogRow row) {
    return AuditEntry(
      sequence: row.sequence,
      id: row.id,
      occurredAt: row.occurredAt.toUtc(),
      userId: row.userId,
      userName: row.userName,
      action: row.action,
      entityType: row.entityType,
      entityId: row.entityId,
      summary: row.summary,
      previousHash: row.previousHash,
      hash: row.hash,
    );
  }

  CompanyProfile _mapCompany(CompanyProfileRow row) {
    return CompanyProfile(
      legalName: row.legalName,
      tradeName: row.tradeName,
      gstin: row.gstin,
      pan: row.pan,
      addressLine1: row.addressLine1,
      addressLine2: row.addressLine2,
      city: row.city,
      state: row.state,
      stateCode: row.stateCode,
      pincode: row.pincode,
      phone: row.phone,
      email: row.email,
      bankName: row.bankName,
      bankAccountNumber: row.bankAccountNumber,
      bankIfsc: row.bankIfsc,
      allowNegativeStock: row.allowNegativeStock,
      updatedAt: row.updatedAt.toUtc(),
    );
  }

  Party _mapParty(PartyRow row) {
    return Party(
      id: row.id,
      kind: PartyKind.fromCode(row.kind),
      code: row.code,
      name: row.name,
      phone: row.phone,
      email: row.email,
      gstin: row.gstin,
      pan: row.pan,
      address: row.address,
      city: row.city,
      state: row.state,
      stateCode: row.stateCode,
      pincode: row.pincode,
      creditDays: row.creditDays,
      openingBalancePaise: row.openingBalancePaise,
      openingBalanceDate: row.openingBalanceDate,
      isActive: row.isActive,
      notes: row.notes,
      createdAt: row.createdAt.toUtc(),
      updatedAt: row.updatedAt.toUtc(),
    );
  }

  Product _mapProduct(ProductRow row) {
    return Product(
      id: row.id,
      code: row.code,
      name: row.name,
      category: row.category,
      hsnCode: row.hsnCode,
      gstRateBasisPoints: row.gstRateBasisPoints,
      unit: StockUnit.fromCode(row.unit),
      purchaseRatePaise: row.purchaseRatePaise,
      saleRatePaise: row.saleRatePaise,
      reorderKg: row.reorderKg,
      reorderPieces: row.reorderPieces,
      reorderBags: row.reorderBags,
      isActive: row.isActive,
      notes: row.notes,
      createdAt: row.createdAt.toUtc(),
      updatedAt: row.updatedAt.toUtc(),
    );
  }

  Warehouse _mapWarehouse(WarehouseRow row) {
    return Warehouse(
      id: row.id,
      code: row.code,
      name: row.name,
      address: row.address,
      isDefault: row.isDefault,
      isActive: row.isActive,
      createdAt: row.createdAt.toUtc(),
      updatedAt: row.updatedAt.toUtc(),
    );
  }

  Account _mapAccount(AccountRow row) {
    return Account(
      id: row.id,
      code: row.code,
      name: row.name,
      type: AccountType.fromCode(row.type),
      isSystem: row.isSystem,
      isTreasury: row.isTreasury,
      isActive: row.isActive,
      createdAt: row.createdAt.toUtc(),
      updatedAt: row.updatedAt.toUtc(),
    );
  }

  DocumentLine _mapDocumentLine(DocumentLineRow row) {
    return DocumentLine(
      productId: row.productId,
      description: row.description,
      qtyKg: row.qtyKg,
      qtyPieces: row.qtyPieces,
      qtyBags: row.qtyBags,
      ratePaise: row.ratePaise,
      discountPaise: row.discountPaise,
      taxablePaise: row.taxablePaise,
      gstRateBasisPoints: row.gstRateBasisPoints,
      cgstPaise: row.cgstPaise,
      sgstPaise: row.sgstPaise,
      igstPaise: row.igstPaise,
      totalPaise: row.totalPaise,
    );
  }

  TradingDocument _mapDocument({
    required DocumentRow row,
    required List<DocumentLine> lines,
    String partyName = '',
    String warehouseName = '',
    String? originalDocumentNumber,
    int allocatedPaise = 0,
  }) {
    return TradingDocument(
      id: row.id,
      type: DocumentType.fromCode(row.type),
      status: DocumentStatus.fromCode(row.status),
      documentNumber: row.documentNumber,
      partyId: row.partyId,
      warehouseId: row.warehouseId,
      date: row.date,
      dueDate: row.dueDate,
      referenceNumber: row.referenceNumber,
      placeOfSupplyStateCode: row.placeOfSupplyStateCode,
      subtotalPaise: row.subtotalPaise,
      discountPaise: row.discountPaise,
      taxablePaise: row.taxablePaise,
      cgstPaise: row.cgstPaise,
      sgstPaise: row.sgstPaise,
      igstPaise: row.igstPaise,
      roundOffPaise: row.roundOffPaise,
      totalPaise: row.totalPaise,
      notes: row.notes,
      originalDocumentId: row.originalDocumentId,
      createdById: row.createdById,
      createdByName: row.createdByName,
      approvedById: row.approvedById,
      approvedByName: row.approvedByName,
      approvedAt: row.approvedAt?.toUtc(),
      cancellationReason: row.cancellationReason,
      createdAt: row.createdAt.toUtc(),
      updatedAt: row.updatedAt.toUtc(),
      lines: lines,
      partyName: partyName,
      warehouseName: warehouseName,
      originalDocumentNumber: originalDocumentNumber,
      allocatedPaise: allocatedPaise,
    );
  }

  Voucher _mapVoucher({
    required VoucherRow row,
    required List<VoucherAllocation> allocations,
    String partyName = '',
    String accountName = '',
    String expenseAccountName = '',
  }) {
    return Voucher(
      id: row.id,
      type: VoucherType.fromCode(row.type),
      status: VoucherStatus.fromCode(row.status),
      voucherNumber: row.voucherNumber,
      partyId: row.partyId,
      accountId: row.accountId,
      expenseAccountId: row.expenseAccountId,
      date: row.date,
      amountPaise: row.amountPaise,
      gstPaise: row.gstPaise,
      mode: row.mode,
      reference: row.reference,
      category: row.category,
      notes: row.notes,
      createdById: row.createdById,
      createdByName: row.createdByName,
      approvedById: row.approvedById,
      approvedByName: row.approvedByName,
      approvedAt: row.approvedAt?.toUtc(),
      cancellationReason: row.cancellationReason,
      createdAt: row.createdAt.toUtc(),
      updatedAt: row.updatedAt.toUtc(),
      allocations: allocations,
      partyName: partyName,
      accountName: accountName,
      expenseAccountName: expenseAccountName,
    );
  }
}
