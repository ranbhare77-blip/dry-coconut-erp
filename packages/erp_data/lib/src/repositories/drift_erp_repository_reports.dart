part of 'drift_erp_repository.dart';

mixin _ReportsRepository on _RepositoryCore {
  DateTime _day(DateTime value) => DateTime(value.year, value.month, value.day);

  @override
  Future<List<PartyBalance>> partyBalances({PartyKind? kind}) async {
    final rows = await _database
        .customSelect(
          'SELECT p.id, p.kind, p.code, p.name, p.phone, p.email, p.gstin, '
          'p.pan, p.address, p.city, p.state, p.state_code, p.pincode, '
          'p.credit_days, p.opening_balance_paise, p.opening_balance_date, '
          'p.is_active, p.notes, p.created_at, p.updated_at, '
          'COALESCE(SUM(jl.debit_paise - jl.credit_paise), 0) AS net_paise '
          'FROM parties p '
          'LEFT JOIN journal_lines jl ON jl.party_id = p.id '
          '${kind == null ? '' : 'WHERE p.kind = ? '}'
          'GROUP BY p.id ORDER BY p.name',
          variables: kind == null
              ? const <Variable<Object>>[]
              : <Variable<Object>>[Variable.withString(kind.code)],
        )
        .get();
    return rows
        .map(
          (row) => PartyBalance(
            party: Party(
              id: row.read<String>('id'),
              kind: PartyKind.fromCode(row.read<String>('kind')),
              code: row.read<String>('code'),
              name: row.read<String>('name'),
              phone: row.read<String>('phone'),
              email: row.read<String>('email'),
              gstin: row.read<String>('gstin'),
              pan: row.read<String>('pan'),
              address: row.read<String>('address'),
              city: row.read<String>('city'),
              state: row.read<String>('state'),
              stateCode: row.read<String>('state_code'),
              pincode: row.read<String>('pincode'),
              creditDays: row.read<int>('credit_days'),
              openingBalancePaise: row.read<int>('opening_balance_paise'),
              openingBalanceDate: DateTime.fromMillisecondsSinceEpoch(
                row.read<int>('opening_balance_date') * 1000,
              ),
              isActive: row.read<bool>('is_active'),
              notes: row.read<String>('notes'),
              createdAt: DateTime.fromMillisecondsSinceEpoch(
                row.read<int>('created_at') * 1000,
              ),
              updatedAt: DateTime.fromMillisecondsSinceEpoch(
                row.read<int>('updated_at') * 1000,
              ),
            ),
            receivablePaise: row.read<int>('net_paise'),
            payablePaise: 0,
          ),
        )
        .map(
          (balance) => balance.party.kind == PartyKind.supplier
              ? PartyBalance(
                  party: balance.party,
                  receivablePaise: 0,
                  payablePaise: -balance.receivablePaise,
                )
              : balance,
        )
        .toList(growable: false);
  }

  @override
  Future<DashboardSnapshot> dashboard(DateTime now) async {
    final today = _day(now);
    final tomorrow = today.add(const Duration(days: 1));
    final monthStart = DateTime(today.year, today.month);
    final financialYear = FinancialYear.forDate(today);
    final todaySales = await _database
        .customSelect(
          'SELECT COALESCE(SUM(CASE WHEN type = ? THEN total_paise ELSE 0 END), 0) '
          '- COALESCE(SUM(CASE WHEN type = ? THEN total_paise ELSE 0 END), 0) '
          'AS value FROM documents '
          'WHERE status = ? AND date >= ? AND date < ?',
          variables: <Variable<Object>>[
            Variable.withString(DocumentType.sale.code),
            Variable.withString(DocumentType.saleReturn.code),
            Variable.withString(DocumentStatus.approved.code),
            Variable.withDateTime(today),
            Variable.withDateTime(tomorrow),
          ],
        )
        .getSingle();
    final monthPurchases = await _database
        .customSelect(
          'SELECT COALESCE(SUM(CASE WHEN type = ? THEN total_paise ELSE 0 END), 0) '
          '- COALESCE(SUM(CASE WHEN type = ? THEN total_paise ELSE 0 END), 0) '
          'AS value FROM documents '
          'WHERE status = ? AND date >= ? AND date < ?',
          variables: <Variable<Object>>[
            Variable.withString(DocumentType.purchase.code),
            Variable.withString(DocumentType.purchaseReturn.code),
            Variable.withString(DocumentStatus.approved.code),
            Variable.withDateTime(monthStart),
            Variable.withDateTime(tomorrow),
          ],
        )
        .getSingle();
    final stock = await stockBalances();
    final balances = await partyBalances();
    final cashBank = await _database
        .customSelect(
          'SELECT COALESCE(SUM(jl.debit_paise - jl.credit_paise), 0) AS value '
          'FROM journal_lines jl JOIN accounts a ON a.id = jl.account_id '
          'WHERE a.is_treasury = 1',
        )
        .getSingle();
    final recent = await listDocuments(status: DocumentStatus.approved);
    return DashboardSnapshot(
      todaySalesPaise: todaySales.read<int>('value'),
      monthPurchasesPaise: monthPurchases.read<int>('value'),
      stockValuePaise: stock.fold(0, (total, row) => total + row.valuePaise),
      receivablesPaise: balances
          .where((row) => row.receivablePaise > 0)
          .fold(0, (total, row) => total + row.receivablePaise),
      payablesPaise: balances
          .where((row) => row.payablePaise > 0)
          .fold(0, (total, row) => total + row.payablePaise),
      cashBankPaise: cashBank.read<int>('value'),
      pendingApprovals: await pendingApprovalCount(),
      lowStockCount: stock.where((row) => row.isLow).length,
      recentDocuments: recent.take(6).toList(growable: false),
      financialYear: financialYear,
    );
  }

  @override
  Future<GstReport> gstReport({
    required DateTime from,
    required DateTime to,
  }) async {
    final start = _day(from);
    final end = _day(to).add(const Duration(days: 1));
    final outward = await _gstRows(
      types: <DocumentType>[DocumentType.sale, DocumentType.saleReturn],
      start: start,
      end: end,
    );
    final inward = await _gstRows(
      types: <DocumentType>[DocumentType.purchase, DocumentType.purchaseReturn],
      start: start,
      end: end,
    );
    return GstReport(
      from: start,
      to: _day(to),
      outward: outward,
      inward: inward,
    );
  }

  Future<List<GstSummaryRow>> _gstRows({
    required List<DocumentType> types,
    required DateTime start,
    required DateTime end,
  }) async {
    final placeholders = List<String>.filled(types.length, '?').join(', ');
    final rows = await _database
        .customSelect(
          'SELECT CASE WHEN p.gstin = \'\' THEN \'B2C\' ELSE \'B2B\' END AS section, '
          'dl.gst_rate_basis_points AS rate, '
          'SUM(CASE WHEN d.type = ? THEN dl.taxable_paise '
          'ELSE -dl.taxable_paise END) AS taxable, '
          'SUM(CASE WHEN d.type = ? THEN dl.cgst_paise '
          'ELSE -dl.cgst_paise END) AS cgst, '
          'SUM(CASE WHEN d.type = ? THEN dl.sgst_paise '
          'ELSE -dl.sgst_paise END) AS sgst, '
          'SUM(CASE WHEN d.type = ? THEN dl.igst_paise '
          'ELSE -dl.igst_paise END) AS igst '
          'FROM document_lines dl '
          'JOIN documents d ON d.id = dl.document_id '
          'JOIN parties p ON p.id = d.party_id '
          'WHERE d.status = ? AND d.date >= ? AND d.date < ? '
          'AND d.type IN ($placeholders) '
          'GROUP BY section, dl.gst_rate_basis_points '
          'ORDER BY section, rate',
          variables: <Variable<Object>>[
            Variable.withString(types.first.code),
            Variable.withString(types.first.code),
            Variable.withString(types.first.code),
            Variable.withString(types.first.code),
            Variable.withString(DocumentStatus.approved.code),
            Variable.withDateTime(start),
            Variable.withDateTime(end),
            ...types.map((type) => Variable.withString(type.code)),
          ],
        )
        .get();
    return rows
        .map(
          (row) => GstSummaryRow(
            section: row.read<String>('section'),
            description: '${row.read<int>('rate') / 100}%',
            taxablePaise: row.read<int>('taxable'),
            cgstPaise: row.read<int>('cgst'),
            sgstPaise: row.read<int>('sgst'),
            igstPaise: row.read<int>('igst'),
          ),
        )
        .toList(growable: false);
  }

  @override
  Future<TrialBalanceReport> trialBalance({
    required DateTime from,
    required DateTime to,
  }) async {
    final end = _day(to).add(const Duration(days: 1));
    final rows = await _database
        .customSelect(
          'SELECT a.id, a.code, a.name, a.type, '
          'COALESCE(SUM(jl.debit_paise), 0) AS debit_paise, '
          'COALESCE(SUM(jl.credit_paise), 0) AS credit_paise '
          'FROM accounts a '
          'LEFT JOIN journal_lines jl ON jl.account_id = a.id '
          'LEFT JOIN journal_entries je ON je.id = jl.journal_id '
          'WHERE a.is_active = 1 AND (je.date IS NULL OR je.date < ?) '
          'GROUP BY a.id '
          'HAVING debit_paise <> 0 OR credit_paise <> 0 '
          'ORDER BY a.code',
          variables: <Variable<Object>>[Variable.withDateTime(end)],
        )
        .get();
    return TrialBalanceReport(
      from: _day(from),
      to: _day(to),
      rows: rows
          .map(
            (row) => TrialBalanceRow(
              accountId: row.read<String>('id'),
              code: row.read<String>('code'),
              name: row.read<String>('name'),
              type: AccountType.fromCode(row.read<String>('type')),
              debitPaise: row.read<int>('debit_paise'),
              creditPaise: row.read<int>('credit_paise'),
            ),
          )
          .toList(growable: false),
    );
  }

  @override
  Future<TradingAccountReport> tradingAccount(FinancialYear year) async {
    final start = year.start;
    final end = year.endExclusive;
    final documents = await _database
        .customSelect(
          'SELECT '
          'COALESCE(SUM(CASE WHEN type = ? THEN taxable_paise ELSE 0 END), 0) '
          'AS sales, '
          'COALESCE(SUM(CASE WHEN type = ? THEN taxable_paise ELSE 0 END), 0) '
          'AS sales_returns, '
          'COALESCE(SUM(CASE WHEN type = ? THEN taxable_paise ELSE 0 END), 0) '
          'AS purchases, '
          'COALESCE(SUM(CASE WHEN type = ? THEN taxable_paise ELSE 0 END), 0) '
          'AS purchase_returns '
          'FROM documents WHERE status = ? AND date >= ? AND date < ?',
          variables: <Variable<Object>>[
            Variable.withString(DocumentType.sale.code),
            Variable.withString(DocumentType.saleReturn.code),
            Variable.withString(DocumentType.purchase.code),
            Variable.withString(DocumentType.purchaseReturn.code),
            Variable.withString(DocumentStatus.approved.code),
            Variable.withDateTime(start),
            Variable.withDateTime(end),
          ],
        )
        .getSingle();
    final opening = await _database
        .customSelect(
          'SELECT COALESCE(SUM(CASE WHEN increase THEN value_paise '
          'ELSE -value_paise END), 0) AS value '
          'FROM stock_movements WHERE date < ?',
          variables: <Variable<Object>>[Variable.withDateTime(start)],
        )
        .getSingle();
    final closing = await _database
        .customSelect(
          'SELECT COALESCE(SUM(CASE WHEN increase THEN value_paise '
          'ELSE -value_paise END), 0) AS value '
          'FROM stock_movements WHERE date < ?',
          variables: <Variable<Object>>[Variable.withDateTime(end)],
        )
        .getSingle();
    final cogs = await _database
        .customSelect(
          'SELECT COALESCE(SUM(jl.debit_paise - jl.credit_paise), 0) AS value '
          'FROM journal_lines jl '
          'JOIN journal_entries je ON je.id = jl.journal_id '
          'WHERE jl.account_id = ? AND je.date >= ? AND je.date < ?',
          variables: <Variable<Object>>[
            Variable.withString(_Acc.cogs),
            Variable.withDateTime(start),
            Variable.withDateTime(end),
          ],
        )
        .getSingle();
    return TradingAccountReport(
      from: start,
      to: year.endInclusive,
      salesPaise: documents.read<int>('sales'),
      salesReturnsPaise: documents.read<int>('sales_returns'),
      openingStockPaise: opening.read<int>('value'),
      purchasesPaise: documents.read<int>('purchases'),
      purchaseReturnsPaise: documents.read<int>('purchase_returns'),
      closingStockPaise: closing.read<int>('value'),
      cogsPaise: cogs.read<int>('value'),
    );
  }

  @override
  Future<ProfitAndLossReport> profitAndLoss({
    required DateTime from,
    required DateTime to,
  }) async {
    final start = _day(from);
    final end = _day(to).add(const Duration(days: 1));
    final rows = await _database
        .customSelect(
          'SELECT a.id, a.code, a.name, a.type, '
          'SUM(jl.debit_paise) AS debit_paise, '
          'SUM(jl.credit_paise) AS credit_paise '
          'FROM journal_lines jl '
          'JOIN journal_entries je ON je.id = jl.journal_id '
          'JOIN accounts a ON a.id = jl.account_id '
          'WHERE je.date >= ? AND je.date < ? '
          'AND a.type IN (?, ?) '
          'GROUP BY a.id ORDER BY a.code',
          variables: <Variable<Object>>[
            Variable.withDateTime(start),
            Variable.withDateTime(end),
            Variable.withString(AccountType.income.code),
            Variable.withString(AccountType.expense.code),
          ],
        )
        .get();
    final income = <AccountBalanceRow>[];
    final expenses = <AccountBalanceRow>[];
    for (final row in rows) {
      final type = AccountType.fromCode(row.read<String>('type'));
      final debit = row.read<int>('debit_paise');
      final credit = row.read<int>('credit_paise');
      final balance = type == AccountType.income
          ? credit - debit
          : debit - credit;
      if (balance == 0) {
        continue;
      }
      final entry = AccountBalanceRow(
        accountId: row.read<String>('id'),
        code: row.read<String>('code'),
        name: row.read<String>('name'),
        balancePaise: balance,
      );
      if (type == AccountType.income) {
        income.add(entry);
      } else {
        expenses.add(entry);
      }
    }
    return ProfitAndLossReport(
      from: start,
      to: _day(to),
      income: income,
      expenses: expenses,
    );
  }

  @override
  Future<BalanceSheetReport> balanceSheet(DateTime asOf) async {
    final end = _day(asOf).add(const Duration(days: 1));
    final rows = await _database
        .customSelect(
          'SELECT a.id, a.code, a.name, a.type, '
          'SUM(jl.debit_paise) AS debit_paise, '
          'SUM(jl.credit_paise) AS credit_paise '
          'FROM journal_lines jl '
          'JOIN journal_entries je ON je.id = jl.journal_id '
          'JOIN accounts a ON a.id = jl.account_id '
          'WHERE je.date < ? AND a.type IN (?, ?, ?) '
          'GROUP BY a.id ORDER BY a.code',
          variables: <Variable<Object>>[
            Variable.withDateTime(end),
            Variable.withString(AccountType.asset.code),
            Variable.withString(AccountType.liability.code),
            Variable.withString(AccountType.equity.code),
          ],
        )
        .get();
    final assets = <AccountBalanceRow>[];
    final liabilities = <AccountBalanceRow>[];
    final equity = <AccountBalanceRow>[];
    for (final row in rows) {
      final type = AccountType.fromCode(row.read<String>('type'));
      final debit = row.read<int>('debit_paise');
      final credit = row.read<int>('credit_paise');
      final balance = type == AccountType.asset
          ? debit - credit
          : credit - debit;
      if (balance == 0) {
        continue;
      }
      final entry = AccountBalanceRow(
        accountId: row.read<String>('id'),
        code: row.read<String>('code'),
        name: row.read<String>('name'),
        balancePaise: balance,
      );
      switch (type) {
        case AccountType.asset:
          assets.add(entry);
          break;
        case AccountType.liability:
          liabilities.add(entry);
          break;
        case AccountType.equity:
          equity.add(entry);
          break;
        case AccountType.income:
        case AccountType.expense:
          break;
      }
    }
    final profit = await _database
        .customSelect(
          'SELECT '
          'COALESCE(SUM(CASE WHEN a.type = ? THEN jl.credit_paise - jl.debit_paise '
          'ELSE 0 END), 0) '
          '- COALESCE(SUM(CASE WHEN a.type = ? THEN jl.debit_paise - jl.credit_paise '
          'ELSE 0 END), 0) AS value '
          'FROM journal_lines jl '
          'JOIN journal_entries je ON je.id = jl.journal_id '
          'JOIN accounts a ON a.id = jl.account_id '
          'WHERE je.date < ? AND a.type IN (?, ?)',
          variables: <Variable<Object>>[
            Variable.withString(AccountType.income.code),
            Variable.withString(AccountType.expense.code),
            Variable.withDateTime(end),
            Variable.withString(AccountType.income.code),
            Variable.withString(AccountType.expense.code),
          ],
        )
        .getSingle();
    return BalanceSheetReport(
      asOf: _day(asOf),
      assets: assets,
      liabilities: liabilities,
      equity: equity,
      netProfitPaise: profit.read<int>('value'),
    );
  }

  @override
  Future<List<FinancialYearRecord>> financialYears() async {
    final stored = await _database.select(_database.financialYears).get();
    final storedMap = <int, FinancialYearRow>{
      for (final row in stored) row.startYear: row,
    };
    final current = FinancialYear.forDate(_now).startYear;
    final years = <int>{
      current - 2,
      current - 1,
      current,
      current + 1,
      ...storedMap.keys,
    }.toList(growable: false)..sort((a, b) => b.compareTo(a));
    return years
        .map((year) {
          final row = storedMap[year];
          return FinancialYearRecord(
            year: FinancialYear(year),
            isClosed: row?.isClosed ?? false,
            closedAt: row?.closedAt,
            closedByName: row?.closedByName,
          );
        })
        .toList(growable: false);
  }

  @override
  Future<void> setFinancialYearClosed({
    required int startYear,
    required bool closed,
    required AppUser actor,
  }) async {
    _require(actor, AppPermission.manageSettings);
    final year = FinancialYear(startYear);
    await _database.transaction(() async {
      if (closed) {
        final openDocs =
            await (_database.select(_database.documents)..where(
                  (table) =>
                      table.date.isBiggerOrEqualValue(year.start) &
                      table.date.isSmallerThanValue(year.endExclusive) &
                      table.status.isIn(<String>[
                        DocumentStatus.draft.code,
                        DocumentStatus.pendingApproval.code,
                        DocumentStatus.rejected.code,
                      ]),
                ))
                .get();
        if (openDocs.isNotEmpty) {
          throw const ConflictFailure(
            'Finish or remove draft and pending documents before closing.',
            code: 'financial_year_open_documents',
          );
        }
        final openVouchers =
            await (_database.select(_database.vouchers)..where(
                  (table) =>
                      table.date.isBiggerOrEqualValue(year.start) &
                      table.date.isSmallerThanValue(year.endExclusive) &
                      table.status.isIn(<String>[
                        VoucherStatus.draft.code,
                        VoucherStatus.pendingApproval.code,
                        VoucherStatus.rejected.code,
                      ]),
                ))
                .get();
        if (openVouchers.isNotEmpty) {
          throw const ConflictFailure(
            'Finish or remove draft and pending vouchers before closing.',
            code: 'financial_year_open_vouchers',
          );
        }
      }
      await _database
          .into(_database.financialYears)
          .insertOnConflictUpdate(
            FinancialYearsCompanion.insert(
              startYear: Value<int>(startYear),
              isClosed: Value<bool>(closed),
              closedAt: Value<DateTime?>(closed ? _now : null),
              closedById: Value<String?>(closed ? actor.id : null),
              closedByName: Value<String?>(closed ? actor.name : null),
            ),
          );
      await _audit(
        userId: actor.id,
        userName: actor.name,
        action: closed ? 'financial_year.closed' : 'financial_year.reopened',
        entityType: 'financial_year',
        entityId: '$startYear',
        summary:
            'Financial year ${year.label} '
            '${closed ? 'closed' : 'reopened'}.',
      );
    });
  }

  // Backup -------------------------------------------------------------------

  Directory? get _backupDirectory {
    final file = databaseFile;
    if (file == null) {
      return null;
    }
    return Directory('${file.parent.path}/backups');
  }

  @override
  Future<List<BackupFile>> listBackups() async {
    final directory = _backupDirectory;
    if (directory == null || !await directory.exists()) {
      return <BackupFile>[];
    }
    final files = await directory
        .list()
        .where((entity) => entity is File && entity.path.endsWith('.sqlite'))
        .cast<File>()
        .toList();
    final backups = <BackupFile>[];
    for (final file in files) {
      final stat = await file.stat();
      backups.add(
        BackupFile(
          path: file.path,
          fileName: file.uri.pathSegments.last,
          sizeBytes: stat.size,
          createdAt: stat.modified,
        ),
      );
    }
    backups.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return backups;
  }

  @override
  Future<BackupFile> createBackup() async {
    final file = databaseFile;
    final directory = _backupDirectory;
    if (file == null || directory == null) {
      throw const StorageFailure(
        'Backups are unavailable for an in-memory workspace.',
        code: 'backup_unavailable',
      );
    }
    await directory.create(recursive: true);
    final now = _now;
    final stamp =
        '${now.year}'
        '${now.month.toString().padLeft(2, '0')}'
        '${now.day.toString().padLeft(2, '0')}-'
        '${now.hour.toString().padLeft(2, '0')}'
        '${now.minute.toString().padLeft(2, '0')}'
        '${now.second.toString().padLeft(2, '0')}';
    final target = File(
      '${directory.path}/dry_coconut_erp-backup-$stamp.sqlite',
    );
    if (await target.exists()) {
      throw const StorageFailure(
        'A backup with this timestamp already exists.',
        code: 'backup_exists',
      );
    }
    try {
      await _database.customStatement('PRAGMA wal_checkpoint(TRUNCATE)');
      await _database.customStatement(
        "VACUUM INTO '${target.path.replaceAll("'", "''")}'",
      );
      await _verifyBackup(target);
      final stat = await target.stat();
      return BackupFile(
        path: target.path,
        fileName: target.uri.pathSegments.last,
        sizeBytes: stat.size,
        createdAt: stat.modified,
      );
    } on AppFailure {
      rethrow;
    } on Object catch (error) {
      throw StorageFailure(
        'The backup could not be created.',
        code: 'backup_failed',
        cause: error,
      );
    }
  }

  Future<void> _verifyBackup(File file) async {
    final database = sqlite.sqlite3.open(
      file.path,
      mode: sqlite.OpenMode.readOnly,
    );
    try {
      final integrity = database.select('PRAGMA quick_check');
      if (integrity.isEmpty ||
          integrity.first.values.first?.toString().toLowerCase() != 'ok') {
        throw const StorageFailure(
          'The backup failed an integrity check.',
          code: 'backup_invalid',
        );
      }
      final applicationId = database
          .select('PRAGMA application_id')
          .first
          .values
          .first;
      final version = database.select('PRAGMA user_version').first.values.first;
      if (applicationId != ErpDatabaseSchema.applicationId ||
          version is! int ||
          version > ErpDatabaseSchema.currentVersion) {
        throw const StorageFailure(
          'The selected file is not a compatible ERP backup.',
          code: 'backup_invalid',
        );
      }
    } finally {
      database.dispose();
    }
  }

  @override
  Future<void> restoreBackup(String path) async {
    final file = databaseFile;
    if (file == null) {
      throw const StorageFailure(
        'Restore is unavailable for an in-memory workspace.',
        code: 'restore_unavailable',
      );
    }
    final source = File(path);
    if (!await source.exists()) {
      throw const NotFoundFailure('The selected backup was not found.');
    }
    await _verifyBackup(source);
    // Capture the current workspace before replacing it.
    await createBackup();
    await _database.close();
    try {
      final temporary = File('${file.path}.restore.tmp');
      await source.copy(temporary.path);
      await temporary.rename(file.path);
      for (final suffix in <String>['-wal', '-shm']) {
        final sidecar = File('${file.path}$suffix');
        if (await sidecar.exists()) {
          await sidecar.delete();
        }
      }
    } on Object catch (error) {
      throw StorageFailure(
        'The backup could not be restored. The previous database is kept in '
        'the backups folder.',
        code: 'restore_failed',
        cause: error,
      );
    }
  }
}
