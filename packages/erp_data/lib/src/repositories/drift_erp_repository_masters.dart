part of 'drift_erp_repository.dart';

mixin _MastersRepository on _RepositoryCore {
  /// Seeds the chart of accounts and default warehouse once.
  @override
  Future<void> initialize() async {
    await _database.transaction(() async {
      final now = _now;
      const accounts = <(String, String, String, AccountType, bool)>[
        (_Acc.cash, '1000', 'Cash in Hand', AccountType.asset, true),
        (_Acc.bank, '1010', 'Bank Account', AccountType.asset, true),
        (
          _Acc.receivable,
          '1100',
          'Accounts Receivable',
          AccountType.asset,
          false,
        ),
        (_Acc.inputCgst, '1200', 'Input CGST', AccountType.asset, false),
        (_Acc.inputSgst, '1210', 'Input SGST', AccountType.asset, false),
        (_Acc.inputIgst, '1220', 'Input IGST', AccountType.asset, false),
        (_Acc.inventory, '1300', 'Inventory', AccountType.asset, false),
        (
          _Acc.payable,
          '2000',
          'Accounts Payable',
          AccountType.liability,
          false,
        ),
        (_Acc.outputCgst, '2100', 'Output CGST', AccountType.liability, false),
        (_Acc.outputSgst, '2110', 'Output SGST', AccountType.liability, false),
        (_Acc.outputIgst, '2120', 'Output IGST', AccountType.liability, false),
        (
          _Acc.openingEquity,
          '3000',
          'Opening Balance Equity',
          AccountType.equity,
          false,
        ),
        (_Acc.capital, '3100', 'Capital', AccountType.equity, false),
        (_Acc.sales, '4000', 'Sales', AccountType.income, false),
        (_Acc.salesReturns, '4010', 'Sales Returns', AccountType.income, false),
        (_Acc.cogs, '5000', 'Cost of Goods Sold', AccountType.expense, false),
        (
          _Acc.stockAdjustment,
          '5010',
          'Stock Adjustment',
          AccountType.expense,
          false,
        ),
        (
          _Acc.directExpenses,
          '5020',
          'Direct Expenses',
          AccountType.expense,
          false,
        ),
        (_Acc.salaries, '5100', 'Salaries', AccountType.expense, false),
        (_Acc.rent, '5110', 'Rent', AccountType.expense, false),
        (_Acc.electricity, '5120', 'Electricity', AccountType.expense, false),
        (_Acc.transport, '5130', 'Transport', AccountType.expense, false),
        (
          _Acc.otherExpenses,
          '5190',
          'Other Expenses',
          AccountType.expense,
          false,
        ),
        (_Acc.roundOff, '5900', 'Round Off', AccountType.income, false),
      ];
      for (final (id, code, name, type, isTreasury) in accounts) {
        await _database
            .into(_database.accounts)
            .insert(
              AccountsCompanion.insert(
                id: id,
                code: code,
                name: name,
                type: type.code,
                isSystem: const Value<bool>(true),
                isTreasury: Value<bool>(isTreasury),
                createdAt: now,
                updatedAt: now,
              ),
              mode: InsertMode.insertOrIgnore,
            );
      }
      final warehouseCount = await _database
          .customSelect('SELECT COUNT(*) AS value FROM warehouses')
          .getSingle();
      if (warehouseCount.read<int>('value') == 0) {
        await _database
            .into(_database.warehouses)
            .insert(
              WarehousesCompanion.insert(
                id: 'wh-main',
                code: 'MAIN',
                name: 'Main warehouse',
                address: const Value<String>(''),
                isDefault: const Value<bool>(true),
                isActive: const Value<bool>(true),
                createdAt: now,
                updatedAt: now,
              ),
            );
      }
    });
    // Keep the number list referenced by the schema documentation.
    assert(_systemAccountCodes.length == 24);
  }

  @override
  Stream<CompanyProfile?> watchCompany() async* {
    yield await loadCompany();
    await for (final _ in _database.tableUpdates(
      TableUpdateQuery.onAllTables(_database.allTables),
    )) {
      yield await loadCompany();
    }
  }

  @override
  Future<CompanyProfile?> loadCompany() async {
    final row = await (_database.select(
      _database.companyProfiles,
    )..where((table) => table.id.equals('primary'))).getSingleOrNull();
    return row == null ? null : _mapCompany(row);
  }

  @override
  Future<void> saveCompany({
    required CompanyProfile profile,
    required AppUser actor,
  }) async {
    _require(actor, AppPermission.manageCompany);
    final legalName = _requireText(
      profile.legalName,
      'Legal name',
      maxLength: 120,
    );
    final tradeName = _optionalText(profile.tradeName, maxLength: 120);
    final state = _requireText(profile.state, 'State', maxLength: 80);
    final stateCode = profile.stateCode.trim();
    if (!RegExp(r'^\d{2}$').hasMatch(stateCode)) {
      throw const ValidationFailure(
        'The state code must contain two digits (for example 27).',
      );
    }
    final gstin = profile.gstin.trim().toUpperCase();
    if (gstin.isNotEmpty) {
      final parsed = Gstin.tryParse(gstin);
      if (parsed == null) {
        throw const ValidationFailure('The GSTIN is not valid.');
      }
      if (parsed.stateCode != stateCode) {
        throw const ValidationFailure(
          'The GSTIN state code must match the company state.',
        );
      }
    }
    final pan = profile.pan.trim().toUpperCase();
    if (pan.isNotEmpty && !RegExp(r'^[A-Z]{5}[0-9]{4}[A-Z]$').hasMatch(pan)) {
      throw const ValidationFailure('The PAN is not valid.');
    }
    final pincode = profile.pincode.trim();
    if (pincode.isNotEmpty && !RegExp(r'^\d{6}$').hasMatch(pincode)) {
      throw const ValidationFailure('The PIN code must contain six digits.');
    }
    final email = profile.email.trim();
    if (email.isNotEmpty &&
        !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      throw const ValidationFailure('The email address is not valid.');
    }
    await _database.transaction(() async {
      final now = _now;
      await _database
          .into(_database.companyProfiles)
          .insertOnConflictUpdate(
            CompanyProfilesCompanion.insert(
              id: 'primary',
              legalName: legalName,
              tradeName: tradeName,
              gstin: gstin,
              pan: pan,
              addressLine1: profile.addressLine1.trim(),
              addressLine2: profile.addressLine2.trim(),
              city: profile.city.trim(),
              state: state,
              stateCode: stateCode,
              pincode: pincode,
              phone: profile.phone.trim(),
              email: email,
              bankName: profile.bankName.trim(),
              bankAccountNumber: profile.bankAccountNumber.trim(),
              bankIfsc: profile.bankIfsc.trim().toUpperCase(),
              allowNegativeStock: Value<bool>(profile.allowNegativeStock),
              updatedAt: now,
            ),
          );
      await _audit(
        userId: actor.id,
        userName: actor.name,
        action: 'company.saved',
        entityType: 'company',
        entityId: 'primary',
        summary: 'Company profile for $legalName saved.',
      );
    });
  }

  @override
  Stream<List<Party>> watchParties({
    PartyKind? kind,
    bool includeInactive = false,
  }) => _watch(() => listParties(kind: kind, includeInactive: includeInactive));

  @override
  Future<List<Party>> listParties({
    PartyKind? kind,
    bool includeInactive = false,
  }) async {
    final query = _database.select(_database.parties);
    if (kind != null) {
      query.where((table) => table.kind.equals(kind.code));
    }
    if (!includeInactive) {
      query.where((table) => table.isActive.equals(true));
    }
    query.orderBy(<OrderClauseGenerator<$PartiesTable>>[
      (table) => OrderingTerm.asc(table.name),
    ]);
    final rows = await query.get();
    return rows.map(_mapParty).toList(growable: false);
  }

  @override
  Future<Party?> loadParty(String id) async {
    final row = await (_database.select(
      _database.parties,
    )..where((table) => table.id.equals(id))).getSingleOrNull();
    return row == null ? null : _mapParty(row);
  }

  @override
  Future<void> saveParty({required Party party, required AppUser actor}) async {
    _require(actor, AppPermission.manageMasters);
    final name = _requireText(party.name, 'Party name', maxLength: 120);
    final state = _requireText(party.state, 'State', maxLength: 80);
    var stateCode = party.stateCode.trim();
    var gstin = party.gstin.trim().toUpperCase();
    if (gstin.isNotEmpty) {
      final parsed = Gstin.tryParse(gstin);
      if (parsed == null) {
        throw const ValidationFailure('The GSTIN is not valid.');
      }
      gstin = parsed.value;
      if (stateCode.isEmpty) {
        stateCode = parsed.stateCode;
      } else if (stateCode != parsed.stateCode) {
        throw const ValidationFailure(
          'The GSTIN state code does not match the party state.',
        );
      }
    }
    if (!RegExp(r'^\d{2}$').hasMatch(stateCode)) {
      throw const ValidationFailure('The state code must contain two digits.');
    }
    final pan = party.pan.trim().toUpperCase();
    if (pan.isNotEmpty && !RegExp(r'^[A-Z]{5}[0-9]{4}[A-Z]$').hasMatch(pan)) {
      throw const ValidationFailure('The PAN is not valid.');
    }
    if (party.creditDays < 0 || party.creditDays > 365) {
      throw const ValidationFailure('Credit days must be between 0 and 365.');
    }
    if (party.openingBalancePaise.abs() > 999999999999) {
      throw const ValidationFailure('The opening balance is too large.');
    }
    await _database.transaction(() async {
      final existing = party.id.isEmpty
          ? null
          : await (_database.select(
              _database.parties,
            )..where((table) => table.id.equals(party.id))).getSingleOrNull();
      final now = _now;
      var code = party.code.trim();
      if (code.isEmpty) {
        code = await _nextPartyCode(party.kind);
      }
      final duplicate =
          await (_database.select(_database.parties)..where(
                (table) =>
                    table.kind.equals(party.kind.code) &
                    table.code.equals(code) &
                    (existing == null
                        ? const Constant(true)
                        : table.id.equals(existing.id).not()),
              ))
              .getSingleOrNull();
      if (duplicate != null) {
        throw ConflictFailure(
          'Party code $code already exists for this party type.',
          code: 'duplicate_party_code',
        );
      }
      if (existing != null &&
          existing.openingBalancePaise != party.openingBalancePaise) {
        throw const ConflictFailure(
          'The opening balance cannot be changed after a party is created. '
          'Use a journal entry instead.',
          code: 'opening_balance_locked',
        );
      }
      final id = existing?.id ?? _newId();
      await _database
          .into(_database.parties)
          .insertOnConflictUpdate(
            PartiesCompanion.insert(
              id: id,
              kind: party.kind.code,
              code: code,
              name: name,
              phone: party.phone.trim(),
              email: party.email.trim(),
              gstin: gstin,
              pan: pan,
              address: party.address.trim(),
              city: party.city.trim(),
              state: state,
              stateCode: stateCode,
              pincode: party.pincode.trim(),
              creditDays: Value<int>(party.creditDays),
              openingBalancePaise: Value<int>(party.openingBalancePaise),
              openingBalanceDate: party.openingBalanceDate,
              isActive: Value<bool>(party.isActive),
              notes: Value<String>(party.notes.trim()),
              createdAt: existing?.createdAt ?? now,
              updatedAt: now,
            ),
          );
      if (existing == null && party.openingBalancePaise != 0) {
        await _postOpeningParty(
          partyId: id,
          kind: party.kind,
          amountPaise: party.openingBalancePaise,
          date: party.openingBalanceDate,
          actor: actor,
          name: name,
        );
      }
      await _audit(
        userId: actor.id,
        userName: actor.name,
        action: existing == null ? 'party.created' : 'party.updated',
        entityType: 'party',
        entityId: id,
        summary: '${party.kind.code} $name ($code) saved.',
      );
    });
  }

  Future<String> _nextPartyCode(PartyKind kind) async {
    final prefix = kind == PartyKind.customer ? 'CUS' : 'SUP';
    final rows =
        await (_database.select(_database.parties)..where(
              (table) =>
                  table.kind.equals(kind.code) & table.code.like('$prefix-%'),
            ))
            .get();
    var highest = 0;
    for (final row in rows) {
      final value = int.tryParse(row.code.substring(prefix.length + 1));
      if (value != null && value > highest) {
        highest = value;
      }
    }
    return '$prefix-${(highest + 1).toString().padLeft(4, '0')}';
  }

  Future<void> _postOpeningParty({
    required String partyId,
    required PartyKind kind,
    required int amountPaise,
    required DateTime date,
    required AppUser actor,
    required String name,
  }) async {
    await _assertFinancialYearOpen(date);
    final amount = amountPaise.abs();
    final List<_JournalInput> lines;
    if (kind == PartyKind.customer) {
      lines = amountPaise > 0
          ? <_JournalInput>[
              _JournalInput(
                accountId: _Acc.receivable,
                debitPaise: amount,
                creditPaise: 0,
                partyId: partyId,
              ),
              _JournalInput(
                accountId: _Acc.openingEquity,
                debitPaise: 0,
                creditPaise: amount,
              ),
            ]
          : <_JournalInput>[
              _JournalInput(
                accountId: _Acc.openingEquity,
                debitPaise: amount,
                creditPaise: 0,
              ),
              _JournalInput(
                accountId: _Acc.receivable,
                debitPaise: 0,
                creditPaise: amount,
                partyId: partyId,
              ),
            ];
    } else {
      lines = amountPaise > 0
          ? <_JournalInput>[
              _JournalInput(
                accountId: _Acc.openingEquity,
                debitPaise: amount,
                creditPaise: 0,
              ),
              _JournalInput(
                accountId: _Acc.payable,
                debitPaise: 0,
                creditPaise: amount,
                partyId: partyId,
              ),
            ]
          : <_JournalInput>[
              _JournalInput(
                accountId: _Acc.payable,
                debitPaise: amount,
                creditPaise: 0,
                partyId: partyId,
              ),
              _JournalInput(
                accountId: _Acc.openingEquity,
                debitPaise: 0,
                creditPaise: amount,
              ),
            ];
    }
    await _postJournal(
      date: date,
      narration: 'Opening balance · $name',
      sourceType: 'party_opening',
      sourceId: partyId,
      createdById: actor.id,
      createdByName: actor.name,
      lines: lines,
    );
  }

  @override
  Stream<List<Product>> watchProducts({bool includeInactive = false}) =>
      _watch(() => listProducts(includeInactive: includeInactive));

  @override
  Future<List<Product>> listProducts({bool includeInactive = false}) async {
    final query = _database.select(_database.products);
    if (!includeInactive) {
      query.where((table) => table.isActive.equals(true));
    }
    query.orderBy(<OrderClauseGenerator<$ProductsTable>>[
      (table) => OrderingTerm.asc(table.name),
    ]);
    final rows = await query.get();
    return rows.map(_mapProduct).toList(growable: false);
  }

  @override
  Future<void> saveProduct({
    required Product product,
    required AppUser actor,
  }) async {
    _require(actor, AppPermission.manageMasters);
    final name = _requireText(product.name, 'Product name', maxLength: 120);
    if (product.gstRateBasisPoints < 0 || product.gstRateBasisPoints > 10000) {
      throw const ValidationFailure('The GST rate is not valid.');
    }
    if (product.purchaseRatePaise < 0 || product.saleRatePaise < 0) {
      throw const ValidationFailure('Rates cannot be negative.');
    }
    if (product.reorderKg < 0 ||
        product.reorderPieces < 0 ||
        product.reorderBags < 0) {
      throw const ValidationFailure('Reorder levels cannot be negative.');
    }
    final hsn = product.hsnCode.trim();
    if (hsn.isNotEmpty && !RegExp(r'^\d{4,8}$').hasMatch(hsn)) {
      throw const ValidationFailure('HSN must contain 4 to 8 digits.');
    }
    await _database.transaction(() async {
      final existing = product.id.isEmpty
          ? null
          : await (_database.select(
              _database.products,
            )..where((table) => table.id.equals(product.id))).getSingleOrNull();
      var code = product.code.trim();
      if (code.isEmpty) {
        code = await _nextProductCode();
      }
      final duplicate =
          await (_database.select(_database.products)..where(
                (table) =>
                    table.code.equals(code) &
                    (existing == null
                        ? const Constant(true)
                        : table.id.equals(existing.id).not()),
              ))
              .getSingleOrNull();
      if (duplicate != null) {
        throw ConflictFailure(
          'Product code $code is already used.',
          code: 'duplicate_product_code',
        );
      }
      final now = _now;
      final id = existing?.id ?? _newId();
      await _database
          .into(_database.products)
          .insertOnConflictUpdate(
            ProductsCompanion.insert(
              id: id,
              code: code,
              name: name,
              category: product.category.trim(),
              hsnCode: hsn,
              gstRateBasisPoints: Value<int>(product.gstRateBasisPoints),
              unit: product.unit.code,
              purchaseRatePaise: Value<int>(product.purchaseRatePaise),
              saleRatePaise: Value<int>(product.saleRatePaise),
              reorderKg: Value<double>(product.reorderKg),
              reorderPieces: Value<double>(product.reorderPieces),
              reorderBags: Value<double>(product.reorderBags),
              isActive: Value<bool>(product.isActive),
              notes: Value<String>(product.notes.trim()),
              createdAt: existing?.createdAt ?? now,
              updatedAt: now,
            ),
          );
      await _audit(
        userId: actor.id,
        userName: actor.name,
        action: existing == null ? 'product.created' : 'product.updated',
        entityType: 'product',
        entityId: id,
        summary: 'Product $name ($code) saved.',
      );
    });
  }

  Future<String> _nextProductCode() async {
    final rows = await (_database.select(
      _database.products,
    )..where((table) => table.code.like('PRD-%'))).get();
    var highest = 0;
    for (final row in rows) {
      final value = int.tryParse(row.code.substring(4));
      if (value != null && value > highest) {
        highest = value;
      }
    }
    return 'PRD-${(highest + 1).toString().padLeft(4, '0')}';
  }

  @override
  Stream<List<Warehouse>> watchWarehouses({bool includeInactive = false}) =>
      _watch(() => listWarehouses(includeInactive: includeInactive));

  @override
  Future<List<Warehouse>> listWarehouses({bool includeInactive = false}) async {
    final query = _database.select(_database.warehouses);
    if (!includeInactive) {
      query.where((table) => table.isActive.equals(true));
    }
    query.orderBy(<OrderClauseGenerator<$WarehousesTable>>[
      (table) => OrderingTerm.desc(table.isDefault),
      (table) => OrderingTerm.asc(table.name),
    ]);
    final rows = await query.get();
    return rows.map(_mapWarehouse).toList(growable: false);
  }

  @override
  Future<void> saveWarehouse({
    required Warehouse warehouse,
    required AppUser actor,
  }) async {
    _require(actor, AppPermission.manageMasters);
    final name = _requireText(warehouse.name, 'Warehouse name', maxLength: 80);
    await _database.transaction(() async {
      final existing = warehouse.id.isEmpty
          ? null
          : await (_database.select(_database.warehouses)
                  ..where((table) => table.id.equals(warehouse.id)))
                .getSingleOrNull();
      var code = warehouse.code.trim().toUpperCase();
      if (code.isEmpty) {
        final count = await _database
            .customSelect('SELECT COUNT(*) AS value FROM warehouses')
            .getSingle();
        code =
            'WH-${(count.read<int>('value') + 1).toString().padLeft(2, '0')}';
      }
      final duplicate =
          await (_database.select(_database.warehouses)..where(
                (table) =>
                    table.code.equals(code) &
                    (existing == null
                        ? const Constant(true)
                        : table.id.equals(existing.id).not()),
              ))
              .getSingleOrNull();
      if (duplicate != null) {
        throw ConflictFailure(
          'Warehouse code $code is already used.',
          code: 'duplicate_warehouse_code',
        );
      }
      final activeOthers =
          await (_database.select(_database.warehouses)..where(
                (table) =>
                    table.id.equals(existing?.id ?? '__none__').not() &
                    table.isActive.equals(true),
              ))
              .get();
      if (existing != null &&
          existing.isDefault &&
          (!warehouse.isActive || !warehouse.isDefault) &&
          activeOthers.isEmpty) {
        throw const ConflictFailure(
          'Add another active warehouse before closing the last one.',
          code: 'last_warehouse',
        );
      }
      final now = _now;
      final id = existing?.id ?? _newId();
      if (warehouse.isDefault) {
        await _database
            .update(_database.warehouses)
            .write(const WarehousesCompanion(isDefault: Value<bool>(false)));
      }
      await _database
          .into(_database.warehouses)
          .insertOnConflictUpdate(
            WarehousesCompanion.insert(
              id: id,
              code: code,
              name: name,
              address: Value<String>(warehouse.address.trim()),
              isDefault: Value<bool>(warehouse.isDefault),
              isActive: Value<bool>(warehouse.isActive),
              createdAt: existing?.createdAt ?? now,
              updatedAt: now,
            ),
          );
      await _audit(
        userId: actor.id,
        userName: actor.name,
        action: existing == null ? 'warehouse.created' : 'warehouse.updated',
        entityType: 'warehouse',
        entityId: id,
        summary: 'Warehouse $name ($code) saved.',
      );
    });
  }

  @override
  Stream<List<Account>> watchAccounts({bool includeInactive = false}) =>
      _watch(() => listAccounts(includeInactive: includeInactive));

  @override
  Future<List<Account>> listAccounts({bool includeInactive = false}) async {
    final query = _database.select(_database.accounts);
    if (!includeInactive) {
      query.where((table) => table.isActive.equals(true));
    }
    query.orderBy(<OrderClauseGenerator<$AccountsTable>>[
      (table) => OrderingTerm.asc(table.code),
    ]);
    final rows = await query.get();
    return rows.map(_mapAccount).toList(growable: false);
  }

  @override
  Future<void> saveAccount({
    required Account account,
    required AppUser actor,
    int openingBalancePaise = 0,
    bool isTreasury = false,
  }) async {
    _require(actor, AppPermission.manageTreasury);
    _validateMoney(openingBalancePaise.abs(), 'Opening balance');
    final name = _requireText(account.name, 'Account name', maxLength: 80);
    await _database.transaction(() async {
      final existing = account.id.isEmpty
          ? null
          : await (_database.select(
              _database.accounts,
            )..where((table) => table.id.equals(account.id))).getSingleOrNull();
      if (existing != null && existing.isSystem) {
        throw const ConflictFailure(
          'System accounts cannot be edited.',
          code: 'system_account',
        );
      }
      if (existing != null && openingBalancePaise != 0) {
        throw const ConflictFailure(
          'An opening balance can only be entered when the account is created.',
          code: 'opening_balance_locked',
        );
      }
      var code = account.code.trim();
      if (code.isEmpty) {
        code = isTreasury
            ? await _nextTreasuryCode()
            : await _nextAccountCode(account.type);
      }
      if (isTreasury && account.type != AccountType.asset) {
        throw const ValidationFailure(
          'Cash and bank accounts must be asset accounts.',
        );
      }
      final duplicate =
          await (_database.select(_database.accounts)..where(
                (table) =>
                    table.code.equals(code) &
                    (existing == null
                        ? const Constant(true)
                        : table.id.equals(existing.id).not()),
              ))
              .getSingleOrNull();
      if (duplicate != null) {
        throw ConflictFailure(
          'Account code $code is already used.',
          code: 'duplicate_account_code',
        );
      }
      final now = _now;
      final id = existing?.id ?? _newId();
      await _database
          .into(_database.accounts)
          .insertOnConflictUpdate(
            AccountsCompanion.insert(
              id: id,
              code: code,
              name: name,
              type: account.type.code,
              isSystem: Value<bool>(existing?.isSystem ?? false),
              isTreasury: Value<bool>(
                isTreasury || (existing?.isTreasury ?? false),
              ),
              isActive: Value<bool>(account.isActive),
              createdAt: existing?.createdAt ?? now,
              updatedAt: now,
            ),
          );
      if (existing == null && openingBalancePaise != 0) {
        await _assertFinancialYearOpen(now);
        final amount = openingBalancePaise.abs();
        final debitNature = account.type.isDebitNature;
        final positive = openingBalancePaise > 0;
        final debitAccount = debitNature == positive;
        await _postJournal(
          date: now,
          narration: 'Opening balance · $name',
          sourceType: 'account_opening',
          sourceId: id,
          createdById: actor.id,
          createdByName: actor.name,
          lines: <_JournalInput>[
            if (debitAccount)
              _JournalInput(accountId: id, debitPaise: amount, creditPaise: 0)
            else
              _JournalInput(
                accountId: _Acc.openingEquity,
                debitPaise: amount,
                creditPaise: 0,
              ),
            if (debitAccount)
              _JournalInput(
                accountId: _Acc.openingEquity,
                debitPaise: 0,
                creditPaise: amount,
              )
            else
              _JournalInput(accountId: id, debitPaise: 0, creditPaise: amount),
          ],
        );
      }
      await _audit(
        userId: actor.id,
        userName: actor.name,
        action: existing == null ? 'account.created' : 'account.updated',
        entityType: 'account',
        entityId: id,
        summary: 'Account $name ($code) saved.',
      );
    });
  }

  Future<String> _nextTreasuryCode() async {
    final rows = await (_database.select(
      _database.accounts,
    )..where((table) => table.isTreasury.equals(true))).get();
    var highest = 1010;
    for (final row in rows) {
      final value = int.tryParse(row.code);
      if (value != null && value >= 1000 && value < 1100 && value > highest) {
        highest = value;
      }
    }
    return '${highest + 10}';
  }

  Future<String> _nextAccountCode(AccountType type) async {
    final start = switch (type) {
      AccountType.asset => 1900,
      AccountType.liability => 2900,
      AccountType.equity => 3900,
      AccountType.income => 4900,
      AccountType.expense => 5900,
    };
    final rows = await (_database.select(
      _database.accounts,
    )..where((table) => table.type.equals(type.code))).get();
    var highest = start;
    for (final row in rows) {
      final value = int.tryParse(row.code);
      if (value != null && value >= start && value > highest) {
        highest = value;
      }
    }
    return '${highest + 10}';
  }
}
