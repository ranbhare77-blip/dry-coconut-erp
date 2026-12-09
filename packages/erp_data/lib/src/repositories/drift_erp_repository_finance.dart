part of 'drift_erp_repository.dart';

mixin _FinanceRepository on _RepositoryCore {
  @override
  Stream<List<Voucher>> watchVouchers({
    VoucherType? type,
    VoucherStatus? status,
    DateTime? from,
    DateTime? to,
  }) => _watch(
    () => listVouchers(type: type, status: status, from: from, to: to),
  );

  @override
  Future<List<Voucher>> listVouchers({
    VoucherType? type,
    VoucherStatus? status,
    DateTime? from,
    DateTime? to,
  }) async {
    final query = _database.select(_database.vouchers);
    if (type != null) {
      query.where((table) => table.type.equals(type.code));
    }
    if (status != null) {
      query.where((table) => table.status.equals(status.code));
    }
    if (from != null) {
      query.where(
        (table) => table.date.isBiggerOrEqualValue(
          DateTime(from.year, from.month, from.day),
        ),
      );
    }
    if (to != null) {
      query.where(
        (table) => table.date.isSmallerThanValue(
          DateTime(to.year, to.month, to.day).add(const Duration(days: 1)),
        ),
      );
    }
    query.orderBy(<OrderClauseGenerator<$VouchersTable>>[
      (table) => OrderingTerm.desc(table.date),
      (table) => OrderingTerm.desc(table.createdAt),
    ]);
    final rows = await query.get();
    if (rows.isEmpty) {
      return <Voucher>[];
    }
    final ids = rows.map((row) => row.id).toList(growable: false);
    final accountIds = <String>{
      for (final row in rows) row.accountId,
      for (final row in rows)
        if (row.expenseAccountId != null) row.expenseAccountId!,
    };
    final partyIds = rows.map((row) => row.partyId).whereType<String>().toSet();
    final accounts = await (_database.select(
      _database.accounts,
    )..where((table) => table.id.isIn(accountIds))).get();
    final parties = partyIds.isEmpty
        ? <PartyRow>[]
        : await (_database.select(
            _database.parties,
          )..where((table) => table.id.isIn(partyIds))).get();
    final allocationRows = await (_database.select(
      _database.voucherAllocations,
    )..where((table) => table.voucherId.isIn(ids))).get();
    final documentIds = allocationRows.map((row) => row.documentId).toSet();
    final documents = documentIds.isEmpty
        ? <DocumentRow>[]
        : await (_database.select(
            _database.documents,
          )..where((table) => table.id.isIn(documentIds))).get();
    final documentNumbers = <String, String>{
      for (final row in documents)
        if (row.documentNumber != null) row.id: row.documentNumber!,
    };
    final accountNames = <String, String>{
      for (final row in accounts) row.id: row.name,
    };
    final partyNames = <String, String>{
      for (final row in parties) row.id: row.name,
    };
    final allocationsByVoucher = <String, List<VoucherAllocation>>{};
    for (final row in allocationRows) {
      allocationsByVoucher
          .putIfAbsent(row.voucherId, () => <VoucherAllocation>[])
          .add(
            VoucherAllocation(
              documentId: row.documentId,
              documentNumber: documentNumbers[row.documentId] ?? '',
              documentType: row.documentType,
              amountPaise: row.amountPaise,
            ),
          );
    }
    return rows
        .map(
          (row) => _mapVoucher(
            row: row,
            allocations:
                allocationsByVoucher[row.id] ?? const <VoucherAllocation>[],
            partyName: partyNames[row.partyId] ?? '',
            accountName: accountNames[row.accountId] ?? '',
            expenseAccountName: row.expenseAccountId == null
                ? ''
                : accountNames[row.expenseAccountId] ?? '',
          ),
        )
        .toList(growable: false);
  }

  @override
  Future<Voucher?> loadVoucher(String id) async {
    final rows = await listVouchers();
    for (final voucher in rows) {
      if (voucher.id == id) {
        return voucher;
      }
    }
    return null;
  }

  @override
  Future<String> previewVoucherNumber(VoucherType type, DateTime date) {
    return _previewNumber(_voucherKind(type), date);
  }

  DocumentKind _voucherKind(VoucherType type) => switch (type) {
    VoucherType.receipt => DocumentKind.receipt,
    VoucherType.payment => DocumentKind.payment,
    VoucherType.expense => DocumentKind.expense,
  };

  AppPermission _voucherPermission(VoucherType type) =>
      type == VoucherType.expense
      ? AppPermission.manageExpenses
      : AppPermission.managePayments;

  @override
  Future<Voucher> saveVoucher({
    required Voucher voucher,
    required AppUser actor,
    required bool submit,
  }) async {
    _require(actor, _voucherPermission(voucher.type));
    await _companyOrThrow();
    final date = DateTime(
      voucher.date.year,
      voucher.date.month,
      voucher.date.day,
    );
    await _assertFinancialYearOpen(date);
    if (voucher.amountPaise <= 0) {
      throw const ValidationFailure('Enter an amount greater than zero.');
    }
    if (voucher.gstPaise < 0 || voucher.gstPaise > voucher.amountPaise) {
      throw const ValidationFailure('The GST amount is not valid.');
    }
    final account = await (_database.select(
      _database.accounts,
    )..where((table) => table.id.equals(voucher.accountId))).getSingleOrNull();
    if (account == null || !account.isActive || !account.isTreasury) {
      throw const ValidationFailure('Select an active cash or bank account.');
    }
    AccountRow? expenseAccount;
    if (voucher.type == VoucherType.expense) {
      if (voucher.expenseAccountId == null) {
        throw const ValidationFailure('Select an expense account.');
      }
      expenseAccount =
          await (_database.select(_database.accounts)
                ..where((table) => table.id.equals(voucher.expenseAccountId!)))
              .getSingleOrNull();
      if (expenseAccount == null ||
          !expenseAccount.isActive ||
          expenseAccount.type != AccountType.expense.code) {
        throw const ValidationFailure('Select an active expense account.');
      }
    } else {
      if (voucher.partyId == null) {
        throw const ValidationFailure('Select a party.');
      }
      final party = await loadParty(voucher.partyId!);
      if (party == null || !party.isActive) {
        throw const ValidationFailure('Select an active party.');
      }
      if (voucher.type == VoucherType.receipt &&
          party.kind != PartyKind.customer) {
        throw const ValidationFailure(
          'Receipts are recorded against customers.',
        );
      }
      if (voucher.type == VoucherType.payment &&
          party.kind != PartyKind.supplier) {
        throw const ValidationFailure(
          'Payments are recorded against suppliers.',
        );
      }
    }
    final id = await _database.transaction(() async {
      final existing = voucher.id.isEmpty
          ? null
          : await (_database.select(
              _database.vouchers,
            )..where((table) => table.id.equals(voucher.id))).getSingleOrNull();
      if (existing != null) {
        if (!VoucherStatus.fromCode(existing.status).isOpen) {
          throw const ConflictFailure(
            'Only draft or rejected vouchers can be edited.',
            code: 'voucher_locked',
          );
        }
        if (existing.type != voucher.type.code) {
          throw const ConflictFailure('A voucher type cannot be changed.');
        }
      }
      final approved =
          submit && roleCan(actor.role, AppPermission.manageApprovals);
      final status = approved
          ? VoucherStatus.approved
          : submit
          ? VoucherStatus.pendingApproval
          : VoucherStatus.draft;
      final number = approved
          ? await _allocateNumber(_voucherKind(voucher.type), date)
          : null;
      final voucherId = existing?.id ?? _newId();
      final now = _now;
      if (existing == null) {
        await _database
            .into(_database.vouchers)
            .insert(
              VouchersCompanion.insert(
                id: voucherId,
                type: voucher.type.code,
                status: status.code,
                voucherNumber: Value<String?>(number),
                partyId: Value<String?>(voucher.partyId),
                accountId: voucher.accountId,
                expenseAccountId: Value<String?>(voucher.expenseAccountId),
                date: date,
                amountPaise: Value<int>(voucher.amountPaise),
                gstPaise: Value<int>(voucher.gstPaise),
                mode: Value<String>(voucher.mode.trim()),
                reference: Value<String>(voucher.reference.trim()),
                category: Value<String>(voucher.category.trim()),
                notes: Value<String>(voucher.notes.trim()),
                createdById: actor.id,
                createdByName: actor.name,
                approvedById: Value<String?>(approved ? actor.id : null),
                approvedByName: Value<String?>(approved ? actor.name : null),
                approvedAt: Value<DateTime?>(approved ? now : null),
                createdAt: now,
                updatedAt: now,
              ),
            );
      } else {
        await (_database.update(
          _database.vouchers,
        )..where((table) => table.id.equals(voucherId))).write(
          VouchersCompanion(
            status: Value<String>(status.code),
            voucherNumber: Value<String?>(number),
            partyId: Value<String?>(voucher.partyId),
            accountId: Value<String>(voucher.accountId),
            expenseAccountId: Value<String?>(voucher.expenseAccountId),
            date: Value<DateTime>(date),
            amountPaise: Value<int>(voucher.amountPaise),
            gstPaise: Value<int>(voucher.gstPaise),
            mode: Value<String>(voucher.mode.trim()),
            reference: Value<String>(voucher.reference.trim()),
            category: Value<String>(voucher.category.trim()),
            notes: Value<String>(voucher.notes.trim()),
            approvedById: Value<String?>(approved ? actor.id : null),
            approvedByName: Value<String?>(approved ? actor.name : null),
            approvedAt: Value<DateTime?>(approved ? now : null),
            updatedAt: Value<DateTime>(now),
          ),
        );
      }
      if (approved) {
        await _allocateVoucher(
          voucherId,
          voucher.type,
          voucher.partyId,
          voucher.amountPaise,
        );
        await _postVoucher(
          voucherId: voucherId,
          type: voucher.type,
          number: number!,
          partyId: voucher.partyId,
          accountId: voucher.accountId,
          expenseAccountId: voucher.expenseAccountId,
          date: date,
          amountPaise: voucher.amountPaise,
          gstPaise: voucher.gstPaise,
          actor: actor,
          narration: voucher.category.trim(),
        );
      }
      await _audit(
        userId: actor.id,
        userName: actor.name,
        action: approved
            ? 'voucher.approved'
            : submit
            ? 'voucher.submitted'
            : 'voucher.draft_saved',
        entityType: 'voucher',
        entityId: voucherId,
        summary:
            '${voucher.type.code} ${number ?? 'draft'} of '
            '₹${(voucher.amountPaise / 100).toStringAsFixed(2)} saved as '
            '${status.code}.',
      );
      return voucherId;
    });
    final saved = await loadVoucher(id);
    if (saved == null) {
      throw const StorageFailure('The voucher could not be reloaded.');
    }
    return saved;
  }

  Future<void> _postVoucher({
    required String voucherId,
    required VoucherType type,
    required String number,
    required String? partyId,
    required String accountId,
    required String? expenseAccountId,
    required DateTime date,
    required int amountPaise,
    required int gstPaise,
    required AppUser actor,
    String narration = '',
  }) async {
    final lines = <_JournalInput>[];
    switch (type) {
      case VoucherType.receipt:
        lines.add(
          _JournalInput(
            accountId: accountId,
            debitPaise: amountPaise,
            creditPaise: 0,
          ),
        );
        lines.add(
          _JournalInput(
            accountId: _Acc.receivable,
            debitPaise: 0,
            creditPaise: amountPaise,
            partyId: partyId,
          ),
        );
        break;
      case VoucherType.payment:
        lines.add(
          _JournalInput(
            accountId: _Acc.payable,
            debitPaise: amountPaise,
            creditPaise: 0,
            partyId: partyId,
          ),
        );
        lines.add(
          _JournalInput(
            accountId: accountId,
            debitPaise: 0,
            creditPaise: amountPaise,
          ),
        );
        break;
      case VoucherType.expense:
        final net = amountPaise - gstPaise;
        if (net > 0) {
          lines.add(
            _JournalInput(
              accountId: expenseAccountId!,
              debitPaise: net,
              creditPaise: 0,
            ),
          );
        }
        if (gstPaise > 0) {
          final cgst = gstPaise ~/ 2;
          final sgst = gstPaise - cgst;
          if (cgst > 0) {
            lines.add(
              _JournalInput(
                accountId: _Acc.inputCgst,
                debitPaise: cgst,
                creditPaise: 0,
              ),
            );
          }
          if (sgst > 0) {
            lines.add(
              _JournalInput(
                accountId: _Acc.inputSgst,
                debitPaise: sgst,
                creditPaise: 0,
              ),
            );
          }
        }
        lines.add(
          _JournalInput(
            accountId: accountId,
            debitPaise: 0,
            creditPaise: amountPaise,
          ),
        );
        break;
    }
    await _postJournal(
      date: date,
      narration: narration.isEmpty
          ? '${type.code} $number'
          : '${type.code} $number · $narration',
      sourceType: type.code,
      sourceId: voucherId,
      createdById: actor.id,
      createdByName: actor.name,
      lines: lines,
    );
  }

  Future<void> _allocateVoucher(
    String voucherId,
    VoucherType type,
    String? partyId,
    int amountPaise,
  ) async {
    if (type == VoucherType.expense || partyId == null) {
      return;
    }
    final documentType = type == VoucherType.receipt
        ? DocumentType.sale
        : DocumentType.purchase;
    final rows = await _database
        .customSelect(
          'SELECT d.id, d.document_number, '
          'd.total_paise - COALESCE(SUM(a.amount_paise), 0) AS outstanding '
          'FROM documents d '
          'LEFT JOIN voucher_allocations a ON a.document_id = d.id '
          'WHERE d.type = ? AND d.status = ? AND d.party_id = ? '
          'GROUP BY d.id '
          'HAVING outstanding > 0 '
          'ORDER BY d.date, d.created_at',
          variables: <Variable<Object>>[
            Variable.withString(documentType.code),
            Variable.withString(DocumentStatus.approved.code),
            Variable.withString(partyId),
          ],
        )
        .get();
    var remaining = amountPaise;
    for (final row in rows) {
      if (remaining <= 0) {
        break;
      }
      final outstanding = row.read<int>('outstanding');
      final allocated = remaining < outstanding ? remaining : outstanding;
      await _database
          .into(_database.voucherAllocations)
          .insert(
            VoucherAllocationsCompanion.insert(
              id: _newId(),
              voucherId: voucherId,
              documentId: row.read<String>('id'),
              documentType: documentType.code,
              amountPaise: allocated,
              createdAt: _now,
            ),
          );
      remaining -= allocated;
    }
  }

  @override
  Future<void> approveVoucher({
    required String voucherId,
    required AppUser actor,
  }) async {
    await _database.transaction(() async {
      final row = await (_database.select(
        _database.vouchers,
      )..where((table) => table.id.equals(voucherId))).getSingleOrNull();
      if (row == null) {
        throw const NotFoundFailure('Voucher not found.');
      }
      _require(actor, AppPermission.manageApprovals);
      if (row.status == VoucherStatus.approved.code) {
        return;
      }
      if (row.status == VoucherStatus.cancelled.code) {
        throw const ConflictFailure('A cancelled voucher cannot be approved.');
      }
      await _assertFinancialYearOpen(row.date);
      final type = VoucherType.fromCode(row.type);
      final number = await _allocateNumber(_voucherKind(type), row.date);
      await _allocateVoucher(voucherId, type, row.partyId, row.amountPaise);
      await _postVoucher(
        voucherId: voucherId,
        type: type,
        number: number,
        partyId: row.partyId,
        accountId: row.accountId,
        expenseAccountId: row.expenseAccountId,
        date: row.date,
        amountPaise: row.amountPaise,
        gstPaise: row.gstPaise,
        actor: actor,
        narration: row.category,
      );
      await (_database.update(
        _database.vouchers,
      )..where((table) => table.id.equals(voucherId))).write(
        VouchersCompanion(
          status: Value<String>(VoucherStatus.approved.code),
          voucherNumber: Value<String?>(number),
          approvedById: Value<String?>(actor.id),
          approvedByName: Value<String?>(actor.name),
          approvedAt: Value<DateTime?>(_now),
          updatedAt: Value<DateTime>(_now),
        ),
      );
      await _audit(
        userId: actor.id,
        userName: actor.name,
        action: 'voucher.approved',
        entityType: 'voucher',
        entityId: voucherId,
        summary: '${row.type} $number approved.',
      );
    });
  }

  @override
  Future<void> cancelVoucher({
    required String voucherId,
    required AppUser actor,
    required String reason,
  }) async {
    final cleanReason = _requireText(reason, 'Cancellation reason');
    await _database.transaction(() async {
      final row = await (_database.select(
        _database.vouchers,
      )..where((table) => table.id.equals(voucherId))).getSingleOrNull();
      if (row == null) {
        throw const NotFoundFailure('Voucher not found.');
      }
      _require(actor, AppPermission.manageApprovals);
      if (row.status != VoucherStatus.approved.code) {
        throw const ConflictFailure('Only approved vouchers can be cancelled.');
      }
      await _assertFinancialYearOpen(row.date);
      final journals =
          await (_database.select(_database.journalEntries)..where(
                (table) =>
                    table.sourceId.equals(voucherId) &
                    table.sourceType.equals(row.type),
              ))
              .get();
      for (final journal in journals) {
        final lines = await (_database.select(
          _database.journalLines,
        )..where((table) => table.journalId.equals(journal.id))).get();
        await _postJournal(
          date: _now,
          narration: 'Cancellation of ${journal.voucherNumber} · $cleanReason',
          sourceType: '${row.type}_cancel',
          sourceId: voucherId,
          createdById: actor.id,
          createdByName: actor.name,
          lines: lines
              .map(
                (line) => _JournalInput(
                  accountId: line.accountId,
                  debitPaise: line.creditPaise,
                  creditPaise: line.debitPaise,
                  partyId: line.partyId,
                ),
              )
              .toList(growable: false),
        );
      }
      await (_database.delete(
        _database.voucherAllocations,
      )..where((table) => table.voucherId.equals(voucherId))).go();
      await (_database.update(
        _database.vouchers,
      )..where((table) => table.id.equals(voucherId))).write(
        VouchersCompanion(
          status: Value<String>(VoucherStatus.cancelled.code),
          cancellationReason: Value<String?>(cleanReason),
          updatedAt: Value<DateTime>(_now),
        ),
      );
      await _audit(
        userId: actor.id,
        userName: actor.name,
        action: 'voucher.cancelled',
        entityType: 'voucher',
        entityId: voucherId,
        summary:
            '${row.type} ${row.voucherNumber ?? 'draft'} cancelled: '
            '$cleanReason.',
      );
    });
  }

  @override
  Future<List<OutstandingDocument>> outstandingInvoices({
    required PartyKind kind,
    String? partyId,
  }) async {
    final type = kind == PartyKind.customer
        ? DocumentType.sale
        : DocumentType.purchase;
    final rows = await _database
        .customSelect(
          'SELECT d.id, d.document_number, d.type, d.date, d.party_id, '
          'p.name AS party_name, d.total_paise, '
          'COALESCE(SUM(a.amount_paise), 0) AS allocated_paise '
          'FROM documents d '
          'JOIN parties p ON p.id = d.party_id '
          'LEFT JOIN voucher_allocations a ON a.document_id = d.id '
          'WHERE d.type = ? AND d.status = ? '
          '${partyId == null ? '' : 'AND d.party_id = ? '}'
          'GROUP BY d.id '
          'HAVING d.total_paise - COALESCE(SUM(a.amount_paise), 0) > 0 '
          'ORDER BY d.date, d.created_at',
          variables: <Variable<Object>>[
            Variable.withString(type.code),
            Variable.withString(DocumentStatus.approved.code),
            if (partyId != null) Variable.withString(partyId),
          ],
        )
        .get();
    return rows
        .map(
          (row) => OutstandingDocument(
            documentId: row.read<String>('id'),
            number: row.read<String?>('document_number') ?? '',
            type: DocumentType.fromCode(row.read<String>('type')),
            date: DateTime.fromMillisecondsSinceEpoch(
              row.read<int>('date') * 1000,
            ),
            partyId: row.read<String>('party_id'),
            partyName: row.read<String>('party_name'),
            totalPaise: row.read<int>('total_paise'),
            allocatedPaise: row.read<int>('allocated_paise'),
          ),
        )
        .toList(growable: false);
  }

  // Manual journals ----------------------------------------------------------

  @override
  Stream<List<JournalEntry>> watchJournalEntries({
    DateTime? from,
    DateTime? to,
  }) => _watch(() => listJournalEntries(from: from, to: to));

  @override
  Future<List<JournalEntry>> listJournalEntries({
    DateTime? from,
    DateTime? to,
  }) async {
    final query = _database.select(_database.journalEntries);
    if (from != null) {
      query.where(
        (table) => table.date.isBiggerOrEqualValue(
          DateTime(from.year, from.month, from.day),
        ),
      );
    }
    if (to != null) {
      query.where(
        (table) => table.date.isSmallerThanValue(
          DateTime(to.year, to.month, to.day).add(const Duration(days: 1)),
        ),
      );
    }
    query.orderBy(<OrderClauseGenerator<$JournalEntriesTable>>[
      (table) => OrderingTerm.desc(table.date),
      (table) => OrderingTerm.desc(table.createdAt),
    ]);
    final rows = await query.get();
    return _hydrateJournals(rows);
  }

  Future<List<JournalEntry>> _hydrateJournals(
    List<JournalEntryRow> rows,
  ) async {
    if (rows.isEmpty) {
      return <JournalEntry>[];
    }
    final ids = rows.map((row) => row.id).toList(growable: false);
    final lineRows = await (_database.select(
      _database.journalLines,
    )..where((table) => table.journalId.isIn(ids))).get();
    final accountIds = lineRows.map((row) => row.accountId).toSet();
    final accounts = await (_database.select(
      _database.accounts,
    )..where((table) => table.id.isIn(accountIds))).get();
    final accountMap = <String, AccountRow>{
      for (final row in accounts) row.id: row,
    };
    final linesByJournal = <String, List<JournalLine>>{};
    for (final row in lineRows) {
      final account = accountMap[row.accountId];
      linesByJournal
          .putIfAbsent(row.journalId, () => <JournalLine>[])
          .add(
            JournalLine(
              accountId: row.accountId,
              accountCode: account?.code ?? '',
              accountName: account?.name ?? '',
              debitPaise: row.debitPaise,
              creditPaise: row.creditPaise,
              notes: row.notes,
            ),
          );
    }
    return rows
        .map(
          (row) => JournalEntry(
            id: row.id,
            voucherNumber: row.voucherNumber,
            date: row.date,
            narration: row.narration,
            sourceType: row.sourceType,
            sourceId: row.sourceId,
            createdByName: row.createdByName,
            createdAt: row.createdAt.toUtc(),
            lines: linesByJournal[row.id] ?? const <JournalLine>[],
          ),
        )
        .toList(growable: false);
  }

  @override
  Future<JournalEntry> postJournal({
    required DateTime date,
    required String narration,
    required List<JournalLineInput> lines,
    required AppUser actor,
  }) async {
    _require(actor, AppPermission.manageAccounting);
    final cleanNarration = _requireText(narration, 'Narration', maxLength: 300);
    final day = DateTime(date.year, date.month, date.day);
    await _assertFinancialYearOpen(day);
    if (lines.length < 2) {
      throw const ValidationFailure(
        'A journal entry needs at least two lines.',
      );
    }
    var debit = 0;
    var credit = 0;
    for (final line in lines) {
      if (line.debitPaise < 0 || line.creditPaise < 0) {
        throw const ValidationFailure('Journal values cannot be negative.');
      }
      if ((line.debitPaise == 0) == (line.creditPaise == 0)) {
        throw const ValidationFailure(
          'Each journal line needs either a debit or a credit.',
        );
      }
      debit += line.debitPaise;
      credit += line.creditPaise;
    }
    if (debit != credit || debit == 0) {
      throw const ValidationFailure(
        'Total debits must equal total credits.',
        code: 'journal_unbalanced',
      );
    }
    final accounts = await listAccounts(includeInactive: false);
    final activeIds = accounts.map((account) => account.id).toSet();
    for (final line in lines) {
      if (!activeIds.contains(line.accountId)) {
        throw const ValidationFailure(
          'Select an active account on every line.',
        );
      }
    }
    final number = await _database.transaction(() async {
      final result = await _postJournal(
        date: day,
        narration: cleanNarration,
        sourceType: 'manual',
        createdById: actor.id,
        createdByName: actor.name,
        lines: lines
            .map(
              (line) => _JournalInput(
                accountId: line.accountId,
                debitPaise: line.debitPaise,
                creditPaise: line.creditPaise,
                notes: line.notes,
              ),
            )
            .toList(growable: false),
      );
      await _audit(
        userId: actor.id,
        userName: actor.name,
        action: 'journal.posted',
        entityType: 'journal',
        entityId: result,
        summary: 'Manual journal $result posted: $cleanNarration.',
      );
      return result;
    });
    final rows = await (_database.select(
      _database.journalEntries,
    )..where((table) => table.voucherNumber.equals(number))).get();
    final hydrated = await _hydrateJournals(rows);
    return hydrated.first;
  }

  @override
  Future<List<LedgerRow>> accountLedger({
    required String accountId,
    required DateTime from,
    required DateTime to,
  }) async {
    final fromDay = DateTime(from.year, from.month, from.day);
    final toExclusive = DateTime(
      to.year,
      to.month,
      to.day,
    ).add(const Duration(days: 1));
    final opening = await _database
        .customSelect(
          'SELECT COALESCE(SUM(jl.debit_paise - jl.credit_paise), 0) AS value '
          'FROM journal_lines jl '
          'JOIN journal_entries je ON je.id = jl.journal_id '
          'WHERE jl.account_id = ? AND je.date < ?',
          variables: <Variable<Object>>[
            Variable.withString(accountId),
            Variable.withDateTime(fromDay),
          ],
        )
        .getSingle();
    final rows = await _database
        .customSelect(
          'SELECT je.date, je.voucher_number, je.narration, '
          'jl.debit_paise, jl.credit_paise '
          'FROM journal_lines jl '
          'JOIN journal_entries je ON je.id = jl.journal_id '
          'WHERE jl.account_id = ? AND je.date >= ? AND je.date < ? '
          'ORDER BY je.date, je.created_at, jl.id',
          variables: <Variable<Object>>[
            Variable.withString(accountId),
            Variable.withDateTime(fromDay),
            Variable.withDateTime(toExclusive),
          ],
        )
        .get();
    var balance = opening.read<int>('value');
    final ledger = <LedgerRow>[];
    for (final row in rows) {
      final debit = row.read<int>('debit_paise');
      final credit = row.read<int>('credit_paise');
      balance += debit - credit;
      ledger.add(
        LedgerRow(
          date: DateTime.fromMillisecondsSinceEpoch(
            row.read<int>('date') * 1000,
          ),
          voucherNumber: row.read<String>('voucher_number'),
          narration: row.read<String>('narration'),
          debitPaise: debit,
          creditPaise: credit,
          balancePaise: balance,
        ),
      );
    }
    return ledger;
  }

  @override
  Future<List<LedgerRow>> partyLedger({
    required String partyId,
    required DateTime from,
    required DateTime to,
  }) async {
    final party = await loadParty(partyId);
    if (party == null) {
      throw const NotFoundFailure('Party not found.');
    }
    final fromDay = DateTime(from.year, from.month, from.day);
    final toExclusive = DateTime(
      to.year,
      to.month,
      to.day,
    ).add(const Duration(days: 1));
    final opening = await _database
        .customSelect(
          'SELECT COALESCE(SUM(jl.debit_paise - jl.credit_paise), 0) AS value '
          'FROM journal_lines jl '
          'JOIN journal_entries je ON je.id = jl.journal_id '
          'WHERE jl.party_id = ? AND je.date < ?',
          variables: <Variable<Object>>[
            Variable.withString(partyId),
            Variable.withDateTime(fromDay),
          ],
        )
        .getSingle();
    final rows = await _database
        .customSelect(
          'SELECT je.date, je.voucher_number, je.narration, '
          'jl.debit_paise, jl.credit_paise '
          'FROM journal_lines jl '
          'JOIN journal_entries je ON je.id = jl.journal_id '
          'WHERE jl.party_id = ? AND je.date >= ? AND je.date < ? '
          'ORDER BY je.date, je.created_at, jl.id',
          variables: <Variable<Object>>[
            Variable.withString(partyId),
            Variable.withDateTime(fromDay),
            Variable.withDateTime(toExclusive),
          ],
        )
        .get();
    final sign = party.kind == PartyKind.supplier ? -1 : 1;
    var balance = opening.read<int>('value') * sign;
    final ledger = <LedgerRow>[];
    for (final row in rows) {
      final debit = row.read<int>('debit_paise');
      final credit = row.read<int>('credit_paise');
      balance += (debit - credit) * sign;
      ledger.add(
        LedgerRow(
          date: DateTime.fromMillisecondsSinceEpoch(
            row.read<int>('date') * 1000,
          ),
          voucherNumber: row.read<String>('voucher_number'),
          narration: row.read<String>('narration'),
          debitPaise: debit,
          creditPaise: credit,
          balancePaise: balance,
        ),
      );
    }
    return ledger;
  }
}
