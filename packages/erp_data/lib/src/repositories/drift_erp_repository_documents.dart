part of 'drift_erp_repository.dart';

mixin _DocumentsRepository on _RepositoryCore {
  DateTime _dateOnly(DateTime value) =>
      DateTime(value.year, value.month, value.day);

  AppPermission _createPermission(DocumentType type) => type.isPurchase
      ? AppPermission.createPurchase
      : AppPermission.createSales;

  AppPermission _approvePermission(DocumentType type) => type.isPurchase
      ? AppPermission.approvePurchase
      : AppPermission.approveSales;

  bool _canApprove(DocumentType type, AppUser actor) =>
      roleCan(actor.role, _approvePermission(type));

  @override
  Stream<List<TradingDocument>> watchDocuments({
    DocumentType? type,
    DocumentStatus? status,
    DateTime? from,
    DateTime? to,
  }) => _watch(
    () => listDocuments(type: type, status: status, from: from, to: to),
  );

  @override
  Future<List<TradingDocument>> listDocuments({
    DocumentType? type,
    DocumentStatus? status,
    DateTime? from,
    DateTime? to,
  }) async {
    final query = _database.select(_database.documents);
    if (type != null) {
      query.where((table) => table.type.equals(type.code));
    }
    if (status != null) {
      query.where((table) => table.status.equals(status.code));
    }
    if (from != null) {
      query.where((table) => table.date.isBiggerOrEqualValue(_dateOnly(from)));
    }
    if (to != null) {
      query.where(
        (table) => table.date.isSmallerThanValue(
          _dateOnly(to).add(const Duration(days: 1)),
        ),
      );
    }
    query.orderBy(<OrderClauseGenerator<$DocumentsTable>>[
      (table) => OrderingTerm.desc(table.date),
      (table) => OrderingTerm.desc(table.createdAt),
    ]);
    final rows = await query.get();
    return _hydrateDocuments(rows);
  }

  Future<List<TradingDocument>> _hydrateDocuments(
    List<DocumentRow> rows,
  ) async {
    if (rows.isEmpty) {
      return <TradingDocument>[];
    }
    final ids = rows.map((row) => row.id).toList(growable: false);
    final partyIds = rows.map((row) => row.partyId).toSet();
    final warehouseIds = rows.map((row) => row.warehouseId).toSet();
    final originalIds = rows
        .map((row) => row.originalDocumentId)
        .whereType<String>()
        .toSet();

    final lineRows =
        await (_database.select(_database.documentLines)
              ..where((table) => table.documentId.isIn(ids))
              ..orderBy(<OrderClauseGenerator<$DocumentLinesTable>>[
                (table) => OrderingTerm.asc(table.lineNumber),
              ]))
            .get();
    final parties = await (_database.select(
      _database.parties,
    )..where((table) => table.id.isIn(partyIds))).get();
    final warehouses = await (_database.select(
      _database.warehouses,
    )..where((table) => table.id.isIn(warehouseIds))).get();
    final originals = originalIds.isEmpty
        ? <DocumentRow>[]
        : await (_database.select(
            _database.documents,
          )..where((table) => table.id.isIn(originalIds))).get();
    final allocationRows =
        await (_database.selectOnly(_database.voucherAllocations)
              ..addColumns(<Expression<Object>>[
                _database.voucherAllocations.documentId,
                _database.voucherAllocations.amountPaise.sum(),
              ])
              ..where(_database.voucherAllocations.documentId.isIn(ids))
              ..groupBy(<Expression<Object>>[
                _database.voucherAllocations.documentId,
              ]))
            .get();

    final partyNames = <String, String>{
      for (final row in parties) row.id: row.name,
    };
    final warehouseNames = <String, String>{
      for (final row in warehouses) row.id: row.name,
    };
    final originalNumbers = <String, String>{
      for (final row in originals)
        if (row.documentNumber != null) row.id: row.documentNumber!,
    };
    final allocated = <String, int>{
      for (final row in allocationRows)
        row.read(_database.voucherAllocations.documentId)!:
            row.read(_database.voucherAllocations.amountPaise.sum()) ?? 0,
    };
    final linesByDocument = <String, List<DocumentLine>>{};
    for (final row in lineRows) {
      linesByDocument
          .putIfAbsent(row.documentId, () => <DocumentLine>[])
          .add(_mapDocumentLine(row));
    }

    return rows
        .map(
          (row) => _mapDocument(
            row: row,
            lines: linesByDocument[row.id] ?? const <DocumentLine>[],
            partyName: partyNames[row.partyId] ?? '',
            warehouseName: warehouseNames[row.warehouseId] ?? '',
            originalDocumentNumber: originalIds.contains(row.originalDocumentId)
                ? originalNumbers[row.originalDocumentId]
                : null,
            allocatedPaise: allocated[row.id] ?? 0,
          ),
        )
        .toList(growable: false);
  }

  @override
  Future<TradingDocument?> loadDocument(String id) async {
    final row = await (_database.select(
      _database.documents,
    )..where((table) => table.id.equals(id))).getSingleOrNull();
    if (row == null) {
      return null;
    }
    final documents = await _hydrateDocuments(<DocumentRow>[row]);
    return documents.first;
  }

  @override
  Future<String> previewDocumentNumber(DocumentType type, DateTime date) {
    return _previewNumber(
      DocumentKind.fromCode(type.code) ?? DocumentKind.purchase,
      date,
    );
  }

  @override
  Future<TradingDocument> saveDocument({
    required TradingDocument document,
    required AppUser actor,
    required bool submit,
  }) async {
    _require(actor, _createPermission(document.type));
    final company = await _companyOrThrow();
    final now = _now;
    final date = _dateOnly(document.date);
    await _assertFinancialYearOpen(date);
    final dueDate = _dateOnly(document.dueDate);
    if (dueDate.isBefore(date)) {
      throw const ValidationFailure('The due date cannot be before the date.');
    }
    final party = await loadParty(document.partyId);
    if (party == null || !party.isActive) {
      throw const ValidationFailure('Select an active party.');
    }
    if (document.type.isPurchase && !party.isSupplierParty) {
      throw const ValidationFailure(
        'A supplier is required for purchase documents.',
      );
    }
    if (document.type.isSale && !party.isCustomerParty) {
      throw const ValidationFailure(
        'A customer is required for sales documents.',
      );
    }
    if (party.kind != PartyKind.supplier && document.type.isPurchase) {
      throw const ValidationFailure('Select a supplier.');
    }
    if (party.kind != PartyKind.customer && document.type.isSale) {
      throw const ValidationFailure('Select a customer.');
    }
    final warehouse =
        await (_database.select(_database.warehouses)
              ..where((table) => table.id.equals(document.warehouseId)))
            .getSingleOrNull();
    if (warehouse == null || !warehouse.isActive) {
      throw const ValidationFailure('Select an active warehouse.');
    }
    final products = await listProducts(includeInactive: true);
    final productMap = <String, Product>{
      for (final product in products) product.id: product,
    };
    if (document.lines.isEmpty) {
      throw const ValidationFailure('Add at least one invoice line.');
    }
    for (final line in document.lines) {
      final product = productMap[line.productId];
      if (product == null) {
        throw const ValidationFailure('A selected product no longer exists.');
      }
    }
    final isInterState = company.isInterState(party.stateCode);
    final DocumentCalculation calculation;
    try {
      calculation = calculateDocument(
        lines: document.lines
            .map(
              (line) => DocumentLineInput(
                productId: line.productId,
                description: line.description,
                qtyKg: line.qtyKg,
                qtyPieces: line.qtyPieces,
                qtyBags: line.qtyBags,
                ratePaise: line.ratePaise,
                discountPaise: line.discountPaise,
                gstRateBasisPoints: line.gstRateBasisPoints,
              ),
            )
            .toList(growable: false),
        isInterState: isInterState,
        primaryUnitIndex: (productId) => productMap[productId]?.unit.index ?? 0,
      );
    } on FormatException catch (error) {
      throw ValidationFailure(error.message);
    }

    final id = await _database.transaction(() async {
      final existing = document.id.isEmpty
          ? null
          : await (_database.select(_database.documents)
                  ..where((table) => table.id.equals(document.id)))
                .getSingleOrNull();
      if (existing != null) {
        if (!DocumentStatus.fromCode(existing.status).isOpen) {
          throw const ConflictFailure(
            'Only draft or rejected documents can be edited.',
            code: 'document_locked',
          );
        }
        if (existing.type != document.type.code) {
          throw const ConflictFailure(
            'A document type cannot be changed.',
            code: 'document_type_locked',
          );
        }
      }
      final originalId = document.type.isReturn
          ? (document.originalDocumentId ?? '')
          : null;
      if (document.type.isReturn) {
        if (originalId == null || originalId.isEmpty) {
          throw const ValidationFailure(
            'Link the original invoice for a return.',
          );
        }
        await _validateReturn(
          returnType: document.type,
          originalId: originalId,
          partyId: document.partyId,
          currentId: existing?.id,
          lines: calculation.lines,
        );
      }
      final approved = submit && _canApprove(document.type, actor);
      final status = approved
          ? DocumentStatus.approved
          : submit
          ? DocumentStatus.pendingApproval
          : DocumentStatus.draft;
      final number = approved
          ? await _allocateNumber(
              DocumentKind.fromCode(document.type.code) ??
                  DocumentKind.purchase,
              date,
            )
          : null;
      final docId = existing?.id ?? _newId();
      final createdAt = existing?.createdAt ?? now;
      if (existing == null) {
        await _database
            .into(_database.documents)
            .insert(
              DocumentsCompanion.insert(
                id: docId,
                type: document.type.code,
                status: status.code,
                documentNumber: Value<String?>(number),
                partyId: document.partyId,
                warehouseId: document.warehouseId,
                date: date,
                dueDate: dueDate,
                referenceNumber: Value<String>(document.referenceNumber.trim()),
                placeOfSupplyStateCode: Value<String>(party.stateCode),
                subtotalPaise: Value<int>(calculation.subtotalPaise),
                discountPaise: Value<int>(calculation.discountPaise),
                taxablePaise: Value<int>(calculation.taxablePaise),
                cgstPaise: Value<int>(calculation.cgstPaise),
                sgstPaise: Value<int>(calculation.sgstPaise),
                igstPaise: Value<int>(calculation.igstPaise),
                roundOffPaise: Value<int>(calculation.roundOffPaise),
                totalPaise: Value<int>(calculation.totalPaise),
                notes: Value<String>(document.notes.trim()),
                originalDocumentId: Value<String?>(originalId),
                createdById: actor.id,
                createdByName: actor.name,
                approvedById: Value<String?>(approved ? actor.id : null),
                approvedByName: Value<String?>(approved ? actor.name : null),
                approvedAt: Value<DateTime?>(approved ? now : null),
                createdAt: createdAt,
                updatedAt: now,
              ),
            );
      } else {
        await (_database.update(
          _database.documents,
        )..where((table) => table.id.equals(docId))).write(
          DocumentsCompanion(
            status: Value<String>(status.code),
            documentNumber: Value<String?>(number),
            partyId: Value<String>(document.partyId),
            warehouseId: Value<String>(document.warehouseId),
            date: Value<DateTime>(date),
            dueDate: Value<DateTime>(dueDate),
            referenceNumber: Value<String>(document.referenceNumber.trim()),
            placeOfSupplyStateCode: Value<String>(party.stateCode),
            subtotalPaise: Value<int>(calculation.subtotalPaise),
            discountPaise: Value<int>(calculation.discountPaise),
            taxablePaise: Value<int>(calculation.taxablePaise),
            cgstPaise: Value<int>(calculation.cgstPaise),
            sgstPaise: Value<int>(calculation.sgstPaise),
            igstPaise: Value<int>(calculation.igstPaise),
            roundOffPaise: Value<int>(calculation.roundOffPaise),
            totalPaise: Value<int>(calculation.totalPaise),
            notes: Value<String>(document.notes.trim()),
            originalDocumentId: Value<String?>(originalId),
            approvedById: Value<String?>(approved ? actor.id : null),
            approvedByName: Value<String?>(approved ? actor.name : null),
            approvedAt: Value<DateTime?>(approved ? now : null),
            updatedAt: Value<DateTime>(now),
          ),
        );
        await (_database.delete(
          _database.documentLines,
        )..where((table) => table.documentId.equals(docId))).go();
      }
      for (var index = 0; index < calculation.lines.length; index++) {
        final line = calculation.lines[index];
        await _database
            .into(_database.documentLines)
            .insert(
              DocumentLinesCompanion.insert(
                id: _newId(),
                documentId: docId,
                lineNumber: index + 1,
                productId: line.productId,
                description: Value<String>(line.description),
                qtyKg: Value<double>(line.qtyKg),
                qtyPieces: Value<double>(line.qtyPieces),
                qtyBags: Value<double>(line.qtyBags),
                ratePaise: Value<int>(line.ratePaise),
                discountPaise: Value<int>(line.discountPaise),
                taxablePaise: Value<int>(line.taxablePaise),
                gstRateBasisPoints: Value<int>(line.gstRateBasisPoints),
                cgstPaise: Value<int>(line.cgstPaise),
                sgstPaise: Value<int>(line.sgstPaise),
                igstPaise: Value<int>(line.igstPaise),
                totalPaise: Value<int>(line.totalPaise),
              ),
            );
      }
      if (approved) {
        await _postDocument(
          documentId: docId,
          number: number!,
          type: document.type,
          partyId: document.partyId,
          warehouseId: document.warehouseId,
          date: date,
          calculation: calculation,
          company: company,
          actor: actor,
          lines: calculation.lines,
          productMap: productMap,
        );
      }
      await _audit(
        userId: actor.id,
        userName: actor.name,
        action: approved
            ? 'document.approved'
            : submit
            ? 'document.submitted'
            : 'document.draft_saved',
        entityType: 'document',
        entityId: docId,
        summary:
            '${document.type.code} ${number ?? 'draft'} for ${party.name} '
            'saved as ${status.code}.',
      );
      return docId;
    });
    final saved = await loadDocument(id);
    if (saved == null) {
      throw const StorageFailure('The document could not be reloaded.');
    }
    return saved;
  }

  Future<void> _validateReturn({
    required DocumentType returnType,
    required String originalId,
    required String partyId,
    required String? currentId,
    required List<DocumentLine> lines,
  }) async {
    final original = await (_database.select(
      _database.documents,
    )..where((table) => table.id.equals(originalId))).getSingleOrNull();
    if (original == null) {
      throw const ValidationFailure('The original invoice was not found.');
    }
    final expected = returnType == DocumentType.purchaseReturn
        ? DocumentType.purchase
        : DocumentType.sale;
    if (original.type != expected.code ||
        original.status != DocumentStatus.approved.code) {
      throw const ValidationFailure(
        'A return must reference an approved invoice of the matching type.',
      );
    }
    if (original.partyId != partyId) {
      throw const ValidationFailure(
        'The return party must match the original invoice.',
      );
    }
    final originalLines = await (_database.select(
      _database.documentLines,
    )..where((table) => table.documentId.equals(original.id))).get();
    final priorReturns =
        await (_database.select(_database.documents)..where(
              (table) =>
                  table.originalDocumentId.equals(original.id) &
                  table.type.equals(returnType.code) &
                  table.status.equals(DocumentStatus.approved.code) &
                  (currentId == null
                      ? const Constant(true)
                      : table.id.equals(currentId).not()),
            ))
            .get();
    final priorLines = priorReturns.isEmpty
        ? <DocumentLineRow>[]
        : await (_database.select(_database.documentLines)..where(
                (table) => table.documentId.isIn(
                  priorReturns.map((row) => row.id).toList(growable: false),
                ),
              ))
              .get();

    final originalTotals = <String, List<double>>{};
    for (final line in originalLines) {
      final values = originalTotals.putIfAbsent(
        line.productId,
        () => <double>[0, 0, 0],
      );
      values[0] += line.qtyKg;
      values[1] += line.qtyPieces;
      values[2] += line.qtyBags;
    }
    final returnedTotals = <String, List<double>>{};
    for (final line in priorLines) {
      final values = returnedTotals.putIfAbsent(
        line.productId,
        () => <double>[0, 0, 0],
      );
      values[0] += line.qtyKg;
      values[1] += line.qtyPieces;
      values[2] += line.qtyBags;
    }
    final newTotals = <String, List<double>>{};
    for (final line in lines) {
      final values = newTotals.putIfAbsent(
        line.productId,
        () => <double>[0, 0, 0],
      );
      values[0] += line.qtyKg;
      values[1] += line.qtyPieces;
      values[2] += line.qtyBags;
    }
    for (final entry in newTotals.entries) {
      final originalQty = originalTotals[entry.key];
      if (originalQty == null) {
        throw const ValidationFailure(
          'A return line is not present on the original invoice.',
        );
      }
      final already = returnedTotals[entry.key] ?? <double>[0, 0, 0];
      for (var index = 0; index < 3; index++) {
        if (entry.value[index] + already[index] > originalQty[index] + 0.0001) {
          throw const ValidationFailure(
            'A return quantity exceeds the original invoice quantity.',
          );
        }
      }
    }
  }

  Future<void> _postDocument({
    required String documentId,
    required String number,
    required DocumentType type,
    required String partyId,
    required String warehouseId,
    required DateTime date,
    required DocumentCalculation calculation,
    required CompanyProfile company,
    required AppUser actor,
    required List<DocumentLine> lines,
    required Map<String, Product> productMap,
  }) async {
    var cogsTotal = 0;
    var stockValueTotal = 0;
    for (final line in lines) {
      final product = productMap[line.productId]!;
      final primaryQty = switch (product.unit) {
        StockUnit.kg => line.qtyKg,
        StockUnit.pieces => line.qtyPieces,
        StockUnit.bags => line.qtyBags,
      };
      final position = await _stockPosition(
        product.id,
        warehouseId,
        product.unit,
      );
      final average = position.averageCostPaise;
      final int movementValue;
      if (type == DocumentType.purchase) {
        movementValue = line.taxablePaise;
      } else if (type == DocumentType.sale) {
        movementValue = (average * primaryQty).round();
        cogsTotal += movementValue;
      } else if (type == DocumentType.purchaseReturn) {
        movementValue = (average * primaryQty).round();
        stockValueTotal += movementValue;
      } else {
        movementValue = (average * primaryQty).round();
      }
      final increase = type.increasesStock;
      if (!increase) {
        await _assertStockAvailable(
          productId: product.id,
          warehouseId: warehouseId,
          product: product,
          allowNegative: company.allowNegativeStock,
          qtyKg: line.qtyKg,
          qtyPieces: line.qtyPieces,
          qtyBags: line.qtyBags,
        );
      }
      await _postStock(
        date: date,
        productId: product.id,
        warehouseId: warehouseId,
        increase: increase,
        qtyKg: line.qtyKg,
        qtyPieces: line.qtyPieces,
        qtyBags: line.qtyBags,
        valuePaise: movementValue,
        sourceType: type.code,
        sourceId: documentId,
        sourceNumber: number,
      );
      if (type == DocumentType.saleReturn) {
        cogsTotal += movementValue;
      }
    }

    final journalLines = <_JournalInput>[];
    switch (type) {
      case DocumentType.purchase:
        journalLines.add(
          _JournalInput(
            accountId: _Acc.inventory,
            debitPaise: calculation.taxablePaise,
            creditPaise: 0,
          ),
        );
        journalLines.addAll(_inputTax(calculation, debit: true));
        journalLines.add(
          _JournalInput(
            accountId: _Acc.payable,
            debitPaise: 0,
            creditPaise: calculation.totalPaise,
            partyId: partyId,
          ),
        );
        break;
      case DocumentType.sale:
        journalLines.add(
          _JournalInput(
            accountId: _Acc.receivable,
            debitPaise: calculation.totalPaise,
            creditPaise: 0,
            partyId: partyId,
          ),
        );
        journalLines.add(
          _JournalInput(
            accountId: _Acc.sales,
            debitPaise: 0,
            creditPaise: calculation.taxablePaise,
          ),
        );
        journalLines.addAll(_outputTax(calculation, debit: false));
        if (cogsTotal > 0) {
          journalLines.add(
            _JournalInput(
              accountId: _Acc.cogs,
              debitPaise: cogsTotal,
              creditPaise: 0,
            ),
          );
          journalLines.add(
            _JournalInput(
              accountId: _Acc.inventory,
              debitPaise: 0,
              creditPaise: cogsTotal,
            ),
          );
        }
        break;
      case DocumentType.purchaseReturn:
        journalLines.add(
          _JournalInput(
            accountId: _Acc.payable,
            debitPaise: calculation.totalPaise,
            creditPaise: 0,
            partyId: partyId,
          ),
        );
        journalLines.add(
          _JournalInput(
            accountId: _Acc.inventory,
            debitPaise: 0,
            creditPaise: stockValueTotal,
          ),
        );
        journalLines.addAll(_inputTax(calculation, debit: false));
        final difference = calculation.taxablePaise - stockValueTotal;
        if (difference != 0) {
          journalLines.add(
            _JournalInput(
              accountId: _Acc.stockAdjustment,
              debitPaise: difference < 0 ? -difference : 0,
              creditPaise: difference > 0 ? difference : 0,
            ),
          );
        }
        break;
      case DocumentType.saleReturn:
        journalLines.add(
          _JournalInput(
            accountId: _Acc.salesReturns,
            debitPaise: calculation.taxablePaise,
            creditPaise: 0,
          ),
        );
        journalLines.addAll(_outputTax(calculation, debit: true));
        journalLines.add(
          _JournalInput(
            accountId: _Acc.receivable,
            debitPaise: 0,
            creditPaise: calculation.totalPaise,
            partyId: partyId,
          ),
        );
        if (cogsTotal > 0) {
          journalLines.add(
            _JournalInput(
              accountId: _Acc.inventory,
              debitPaise: cogsTotal,
              creditPaise: 0,
            ),
          );
          journalLines.add(
            _JournalInput(
              accountId: _Acc.cogs,
              debitPaise: 0,
              creditPaise: cogsTotal,
            ),
          );
        }
        break;
    }
    final roundOff = _roundOffLine(
      calculation.roundOffPaise,
      totalIsDebit:
          type == DocumentType.sale || type == DocumentType.purchaseReturn,
    );
    if (roundOff != null) {
      journalLines.add(roundOff);
    }
    await _postJournal(
      date: date,
      narration: '${type.code} $number',
      sourceType: type.code,
      sourceId: documentId,
      createdById: actor.id,
      createdByName: actor.name,
      lines: journalLines,
    );
  }

  List<_JournalInput> _inputTax(
    DocumentCalculation calculation, {
    required bool debit,
  }) {
    return <_JournalInput>[
      if (calculation.cgstPaise > 0)
        _JournalInput(
          accountId: _Acc.inputCgst,
          debitPaise: debit ? calculation.cgstPaise : 0,
          creditPaise: debit ? 0 : calculation.cgstPaise,
        ),
      if (calculation.sgstPaise > 0)
        _JournalInput(
          accountId: _Acc.inputSgst,
          debitPaise: debit ? calculation.sgstPaise : 0,
          creditPaise: debit ? 0 : calculation.sgstPaise,
        ),
      if (calculation.igstPaise > 0)
        _JournalInput(
          accountId: _Acc.inputIgst,
          debitPaise: debit ? calculation.igstPaise : 0,
          creditPaise: debit ? 0 : calculation.igstPaise,
        ),
    ];
  }

  List<_JournalInput> _outputTax(
    DocumentCalculation calculation, {
    required bool debit,
  }) {
    return <_JournalInput>[
      if (calculation.cgstPaise > 0)
        _JournalInput(
          accountId: _Acc.outputCgst,
          debitPaise: debit ? calculation.cgstPaise : 0,
          creditPaise: debit ? 0 : calculation.cgstPaise,
        ),
      if (calculation.sgstPaise > 0)
        _JournalInput(
          accountId: _Acc.outputSgst,
          debitPaise: debit ? calculation.sgstPaise : 0,
          creditPaise: debit ? 0 : calculation.sgstPaise,
        ),
      if (calculation.igstPaise > 0)
        _JournalInput(
          accountId: _Acc.outputIgst,
          debitPaise: debit ? calculation.igstPaise : 0,
          creditPaise: debit ? 0 : calculation.igstPaise,
        ),
    ];
  }

  _JournalInput? _roundOffLine(
    int roundOffPaise, {
    required bool totalIsDebit,
  }) {
    if (roundOffPaise == 0) {
      return null;
    }
    final positive = roundOffPaise > 0;
    final debit = totalIsDebit ? !positive : positive;
    final amount = roundOffPaise.abs();
    return _JournalInput(
      accountId: _Acc.roundOff,
      debitPaise: debit ? amount : 0,
      creditPaise: debit ? 0 : amount,
    );
  }

  @override
  Future<void> approveDocument({
    required String documentId,
    required AppUser actor,
  }) async {
    await _database.transaction(() async {
      final row = await (_database.select(
        _database.documents,
      )..where((table) => table.id.equals(documentId))).getSingleOrNull();
      if (row == null) {
        throw const NotFoundFailure('Document not found.');
      }
      final type = DocumentType.fromCode(row.type);
      _require(actor, _approvePermission(type));
      if (row.status == DocumentStatus.approved.code) {
        return;
      }
      if (row.status == DocumentStatus.cancelled.code) {
        throw const ConflictFailure('A cancelled document cannot be approved.');
      }
      await _assertFinancialYearOpen(row.date);
      final lines = await (_database.select(
        _database.documentLines,
      )..where((table) => table.documentId.equals(documentId))).get();
      if (lines.isEmpty) {
        throw const ValidationFailure('The document has no lines.');
      }
      final products = await listProducts(includeInactive: true);
      final productMap = <String, Product>{
        for (final product in products) product.id: product,
      };
      final company = await _companyOrThrow();
      final calc = calculateDocument(
        lines: lines
            .map(
              (line) => DocumentLineInput(
                productId: line.productId,
                description: line.description,
                qtyKg: line.qtyKg,
                qtyPieces: line.qtyPieces,
                qtyBags: line.qtyBags,
                ratePaise: line.ratePaise,
                discountPaise: line.discountPaise,
                gstRateBasisPoints: line.gstRateBasisPoints,
              ),
            )
            .toList(growable: false),
        isInterState: company.isInterState(row.placeOfSupplyStateCode),
        primaryUnitIndex: (productId) => productMap[productId]?.unit.index ?? 0,
      );
      final number = await _allocateNumber(
        DocumentKind.fromCode(row.type) ?? DocumentKind.purchase,
        row.date,
      );
      await (_database.update(
        _database.documents,
      )..where((table) => table.id.equals(documentId))).write(
        DocumentsCompanion(
          status: Value<String>(DocumentStatus.approved.code),
          documentNumber: Value<String?>(number),
          subtotalPaise: Value<int>(calc.subtotalPaise),
          discountPaise: Value<int>(calc.discountPaise),
          taxablePaise: Value<int>(calc.taxablePaise),
          cgstPaise: Value<int>(calc.cgstPaise),
          sgstPaise: Value<int>(calc.sgstPaise),
          igstPaise: Value<int>(calc.igstPaise),
          roundOffPaise: Value<int>(calc.roundOffPaise),
          totalPaise: Value<int>(calc.totalPaise),
          approvedById: Value<String?>(actor.id),
          approvedByName: Value<String?>(actor.name),
          approvedAt: Value<DateTime?>(_now),
          updatedAt: Value<DateTime>(_now),
        ),
      );
      await _postDocument(
        documentId: documentId,
        number: number,
        type: type,
        partyId: row.partyId,
        warehouseId: row.warehouseId,
        date: row.date,
        calculation: calc,
        company: company,
        actor: actor,
        lines: calc.lines,
        productMap: productMap,
      );
      await _audit(
        userId: actor.id,
        userName: actor.name,
        action: 'document.approved',
        entityType: 'document',
        entityId: documentId,
        summary: '${row.type} $number approved.',
      );
    });
  }

  @override
  Future<void> rejectDocument({
    required String documentId,
    required AppUser actor,
    String? reason,
  }) async {
    await _database.transaction(() async {
      final row = await (_database.select(
        _database.documents,
      )..where((table) => table.id.equals(documentId))).getSingleOrNull();
      if (row == null) {
        throw const NotFoundFailure('Document not found.');
      }
      _require(actor, _approvePermission(DocumentType.fromCode(row.type)));
      if (row.status == DocumentStatus.approved.code) {
        throw const ConflictFailure(
          'Approved documents must be cancelled, not rejected.',
        );
      }
      await (_database.update(
        _database.documents,
      )..where((table) => table.id.equals(documentId))).write(
        DocumentsCompanion(
          status: Value<String>(DocumentStatus.rejected.code),
          cancellationReason: Value<String?>(
            (reason ?? 'Rejected').trim().isEmpty ? 'Rejected' : reason!.trim(),
          ),
          updatedAt: Value<DateTime>(_now),
        ),
      );
      await _audit(
        userId: actor.id,
        userName: actor.name,
        action: 'document.rejected',
        entityType: 'document',
        entityId: documentId,
        summary: '${row.type} ${row.documentNumber ?? 'draft'} rejected.',
      );
    });
  }

  @override
  Future<void> cancelDocument({
    required String documentId,
    required AppUser actor,
    required String reason,
  }) async {
    final cleanReason = _requireText(reason, 'Cancellation reason');
    await _database.transaction(() async {
      final row = await (_database.select(
        _database.documents,
      )..where((table) => table.id.equals(documentId))).getSingleOrNull();
      if (row == null) {
        throw const NotFoundFailure('Document not found.');
      }
      _require(actor, _approvePermission(DocumentType.fromCode(row.type)));
      if (row.status != DocumentStatus.approved.code) {
        throw const ConflictFailure(
          'Only approved documents can be cancelled.',
        );
      }
      final linked =
          await (_database.select(_database.documents)..where(
                (table) =>
                    table.originalDocumentId.equals(documentId) &
                    table.status.equals(DocumentStatus.approved.code),
              ))
              .get();
      if (linked.isNotEmpty) {
        throw const ConflictFailure(
          'Cancel linked return documents first.',
          code: 'document_has_returns',
        );
      }
      await _assertFinancialYearOpen(row.date);
      final movements =
          await (_database.select(_database.stockMovements)..where(
                (table) =>
                    table.sourceId.equals(documentId) &
                    table.sourceType.equals(row.type),
              ))
              .get();
      final products = await listProducts(includeInactive: true);
      final productMap = <String, Product>{
        for (final product in products) product.id: product,
      };
      final company = await _companyOrThrow();
      for (final movement in movements) {
        final product = productMap[movement.productId];
        if (product == null) {
          continue;
        }
        if (movement.increase && !company.allowNegativeStock) {
          await _assertStockAvailable(
            productId: movement.productId,
            warehouseId: movement.warehouseId,
            product: product,
            allowNegative: false,
            qtyKg: movement.qtyKg,
            qtyPieces: movement.qtyPieces,
            qtyBags: movement.qtyBags,
          );
        }
        await _postStock(
          date: _now,
          productId: movement.productId,
          warehouseId: movement.warehouseId,
          increase: !movement.increase,
          qtyKg: movement.qtyKg,
          qtyPieces: movement.qtyPieces,
          qtyBags: movement.qtyBags,
          valuePaise: movement.valuePaise,
          sourceType: '${row.type}_cancel',
          sourceId: documentId,
          sourceNumber: row.documentNumber ?? '',
          notes: 'Cancellation: $cleanReason',
        );
      }
      final journals =
          await (_database.select(_database.journalEntries)..where(
                (table) =>
                    table.sourceId.equals(documentId) &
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
          sourceId: documentId,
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
      )..where((table) => table.documentId.equals(documentId))).go();
      await (_database.update(
        _database.documents,
      )..where((table) => table.id.equals(documentId))).write(
        DocumentsCompanion(
          status: Value<String>(DocumentStatus.cancelled.code),
          cancellationReason: Value<String?>(cleanReason),
          updatedAt: Value<DateTime>(_now),
        ),
      );
      await _audit(
        userId: actor.id,
        userName: actor.name,
        action: 'document.cancelled',
        entityType: 'document',
        entityId: documentId,
        summary:
            '${row.type} ${row.documentNumber ?? 'draft'} cancelled: '
            '$cleanReason.',
      );
    });
  }

  @override
  Future<int> pendingApprovalCount() async {
    final docs = await _database
        .customSelect(
          'SELECT COUNT(*) AS value FROM documents WHERE status = ?',
          variables: <Variable<Object>>[
            Variable.withString(DocumentStatus.pendingApproval.code),
          ],
        )
        .getSingle();
    final vouchers = await _database
        .customSelect(
          'SELECT COUNT(*) AS value FROM vouchers WHERE status = ?',
          variables: <Variable<Object>>[
            Variable.withString(VoucherStatus.pendingApproval.code),
          ],
        )
        .getSingle();
    return docs.read<int>('value') + vouchers.read<int>('value');
  }

  // Stock --------------------------------------------------------------------

  @override
  Stream<List<StockBalance>> watchStock({String? warehouseId}) =>
      _watch(() => stockBalances(warehouseId: warehouseId));

  @override
  Future<List<StockBalance>> stockBalances({String? warehouseId}) async {
    final rows = await _database
        .customSelect(
          'SELECT s.product_id, s.warehouse_id, '
          'p.code AS product_code, p.name AS product_name, p.unit AS product_unit, '
          'p.reorder_kg, p.reorder_pieces, p.reorder_bags, '
          'w.name AS warehouse_name, '
          'SUM(CASE WHEN s.increase THEN s.qty_kg ELSE -s.qty_kg END) AS qty_kg, '
          'SUM(CASE WHEN s.increase THEN s.qty_pieces ELSE -s.qty_pieces END) '
          'AS qty_pieces, '
          'SUM(CASE WHEN s.increase THEN s.qty_bags ELSE -s.qty_bags END) '
          'AS qty_bags, '
          'SUM(CASE WHEN s.increase THEN s.value_paise ELSE -s.value_paise END) '
          'AS value_paise '
          'FROM stock_movements s '
          'JOIN products p ON p.id = s.product_id '
          'JOIN warehouses w ON w.id = s.warehouse_id '
          '${warehouseId == null ? '' : 'WHERE s.warehouse_id = ? '}'
          'GROUP BY s.product_id, s.warehouse_id '
          'ORDER BY p.name, w.name',
          variables: warehouseId == null
              ? const <Variable<Object>>[]
              : <Variable<Object>>[Variable.withString(warehouseId)],
        )
        .get();
    return rows
        .map(
          (row) => StockBalance(
            productId: row.read<String>('product_id'),
            productCode: row.read<String>('product_code'),
            productName: row.read<String>('product_name'),
            unit: StockUnit.fromCode(row.read<String>('product_unit')),
            warehouseId: row.read<String>('warehouse_id'),
            warehouseName: row.read<String>('warehouse_name'),
            qtyKg: row.read<double>('qty_kg'),
            qtyPieces: row.read<double>('qty_pieces'),
            qtyBags: row.read<double>('qty_bags'),
            valuePaise: row.read<int>('value_paise'),
            reorderKg: row.read<double>('reorder_kg'),
            reorderPieces: row.read<double>('reorder_pieces'),
            reorderBags: row.read<double>('reorder_bags'),
          ),
        )
        .toList(growable: false);
  }

  @override
  Stream<List<StockMovement>> watchStockMovements({
    String? productId,
    String? warehouseId,
    int limit = 200,
  }) => _watch(
    () => stockMovements(
      productId: productId,
      warehouseId: warehouseId,
      limit: limit,
    ),
  );

  @override
  Future<List<StockMovement>> stockMovements({
    String? productId,
    String? warehouseId,
    int limit = 200,
  }) async {
    final query = _database.select(_database.stockMovements);
    if (productId != null) {
      query.where((table) => table.productId.equals(productId));
    }
    if (warehouseId != null) {
      query.where((table) => table.warehouseId.equals(warehouseId));
    }
    query.orderBy(<OrderClauseGenerator<$StockMovementsTable>>[
      (table) => OrderingTerm.desc(table.date),
      (table) => OrderingTerm.desc(table.createdAt),
    ]);
    query.limit(limit.clamp(1, 1000));
    final rows = await query.get();
    if (rows.isEmpty) {
      return <StockMovement>[];
    }
    final products =
        await (_database.select(_database.products)..where(
              (table) =>
                  table.id.isIn(rows.map((row) => row.productId).toSet()),
            ))
            .get();
    final warehouses =
        await (_database.select(_database.warehouses)..where(
              (table) =>
                  table.id.isIn(rows.map((row) => row.warehouseId).toSet()),
            ))
            .get();
    final productNames = <String, String>{
      for (final row in products) row.id: row.name,
    };
    final warehouseNames = <String, String>{
      for (final row in warehouses) row.id: row.name,
    };
    return rows
        .map(
          (row) => StockMovement(
            id: row.id,
            date: row.date,
            productId: row.productId,
            productName: productNames[row.productId] ?? '',
            warehouseId: row.warehouseId,
            warehouseName: warehouseNames[row.warehouseId] ?? '',
            increase: row.increase,
            qtyKg: row.qtyKg,
            qtyPieces: row.qtyPieces,
            qtyBags: row.qtyBags,
            valuePaise: row.valuePaise,
            sourceType: row.sourceType,
            sourceNumber: row.sourceNumber,
            notes: row.notes,
          ),
        )
        .toList(growable: false);
  }

  @override
  Future<void> adjustStock({
    required String productId,
    required String warehouseId,
    required double qtyKg,
    required double qtyPieces,
    required double qtyBags,
    required bool increase,
    required int valuePaise,
    required String reason,
    bool opening = false,
    required AppUser actor,
  }) async {
    _require(actor, AppPermission.manageStock);
    final cleanReason = _requireText(reason, 'Adjustment reason');
    _validateQuantity(qtyKg, 'KG quantity');
    _validateQuantity(qtyPieces, 'Pieces quantity');
    _validateQuantity(qtyBags, 'Bags quantity');
    _validateMoney(valuePaise, 'Adjustment value');
    if (qtyKg == 0 && qtyPieces == 0 && qtyBags == 0) {
      throw const ValidationFailure('Enter at least one quantity.');
    }
    if (opening && !increase) {
      throw const ValidationFailure('Opening stock can only increase stock.');
    }
    final product = await (_database.select(
      _database.products,
    )..where((table) => table.id.equals(productId))).getSingleOrNull();
    if (product == null) {
      throw const NotFoundFailure('Product not found.');
    }
    final mapped = _mapProduct(product);
    await _database.transaction(() async {
      final date = _dateOnly(_now);
      await _assertFinancialYearOpen(date);
      final position = await _stockPosition(
        productId,
        warehouseId,
        mapped.unit,
      );
      final primaryQty = switch (mapped.unit) {
        StockUnit.kg => qtyKg,
        StockUnit.pieces => qtyPieces,
        StockUnit.bags => qtyBags,
      };
      final resolvedValue = increase
          ? (valuePaise > 0
                ? valuePaise
                : (position.averageCostPaise * primaryQty).round())
          : (position.averageCostPaise * primaryQty).round();
      if (!increase) {
        await _assertStockAvailable(
          productId: productId,
          warehouseId: warehouseId,
          product: mapped,
          allowNegative: false,
          qtyKg: qtyKg,
          qtyPieces: qtyPieces,
          qtyBags: qtyBags,
        );
      }
      final reference =
          'ADJ/${date.year}${date.month.toString().padLeft(2, '0')}'
          '${date.day.toString().padLeft(2, '0')}-${_now.millisecondsSinceEpoch}';
      await _postStock(
        date: date,
        productId: productId,
        warehouseId: warehouseId,
        increase: increase,
        qtyKg: qtyKg,
        qtyPieces: qtyPieces,
        qtyBags: qtyBags,
        valuePaise: resolvedValue,
        sourceType: opening ? 'opening_stock' : 'adjustment',
        sourceNumber: reference,
        notes: cleanReason,
      );
      if (resolvedValue > 0) {
        final counterAccount = opening
            ? _Acc.openingEquity
            : _Acc.stockAdjustment;
        final journalLines = increase
            ? <_JournalInput>[
                _JournalInput(
                  accountId: _Acc.inventory,
                  debitPaise: resolvedValue,
                  creditPaise: 0,
                ),
                _JournalInput(
                  accountId: counterAccount,
                  debitPaise: 0,
                  creditPaise: resolvedValue,
                ),
              ]
            : <_JournalInput>[
                _JournalInput(
                  accountId: counterAccount,
                  debitPaise: resolvedValue,
                  creditPaise: 0,
                ),
                _JournalInput(
                  accountId: _Acc.inventory,
                  debitPaise: 0,
                  creditPaise: resolvedValue,
                ),
              ];
        await _postJournal(
          date: date,
          narration:
              '${opening ? 'Opening stock' : 'Stock adjustment'} · '
              '${mapped.name} · $cleanReason',
          sourceType: opening ? 'opening_stock' : 'adjustment',
          createdById: actor.id,
          createdByName: actor.name,
          lines: journalLines,
        );
      }
      await _audit(
        userId: actor.id,
        userName: actor.name,
        action: opening ? 'stock.opening' : 'stock.adjusted',
        entityType: 'product',
        entityId: productId,
        summary:
            '${mapped.name} ${increase ? 'increased' : 'decreased'} in stock: '
            '$cleanReason.',
      );
    });
  }
}
