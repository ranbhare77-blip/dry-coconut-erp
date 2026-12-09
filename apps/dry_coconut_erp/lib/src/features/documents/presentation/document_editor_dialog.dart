import 'package:erp_core/erp_core.dart';
import 'package:erp_ui/erp_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/data_providers.dart';
import '../../../core/repository/repository_provider.dart';
import '../../../localization/app_localizations.dart';
import '../../../localization/formatters.dart';
import '../../../localization/labels.dart';
import '../../../widgets/common.dart';
import '../../auth/application/session_controller.dart';

Future<bool?> showDocumentEditor(
  BuildContext context, {
  required DocumentType type,
  TradingDocument? existing,
}) {
  return showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (context) => _DocumentEditorDialog(type: type, existing: existing),
  );
}

class _LineDraft {
  _LineDraft({
    required this.productId,
    required this.description,
    required this.qtyKg,
    required this.qtyPieces,
    required this.qtyBags,
    required this.rate,
    required this.discount,
    required this.gstRate,
  });

  factory _LineDraft.fromLine(DocumentLine line) {
    return _LineDraft(
      productId: line.productId,
      description: TextEditingController(text: line.description),
      qtyKg: TextEditingController(
        text: formatQty(line.qtyKg) == '0' ? '' : formatQty(line.qtyKg),
      ),
      qtyPieces: TextEditingController(
        text: formatQty(line.qtyPieces) == '0' ? '' : formatQty(line.qtyPieces),
      ),
      qtyBags: TextEditingController(
        text: formatQty(line.qtyBags) == '0' ? '' : formatQty(line.qtyBags),
      ),
      rate: TextEditingController(
        text: formatMoney(line.ratePaise, withSymbol: false),
      ),
      discount: TextEditingController(
        text: line.discountPaise == 0
            ? ''
            : formatMoney(line.discountPaise, withSymbol: false),
      ),
      gstRate: TextEditingController(
        text: (line.gstRateBasisPoints / 100).toString(),
      ),
    );
  }

  factory _LineDraft.fromProduct(Product product) {
    final rate = product.purchaseRatePaise > 0
        ? product.purchaseRatePaise
        : product.saleRatePaise;
    return _LineDraft(
      productId: product.id,
      description: TextEditingController(),
      qtyKg: TextEditingController(),
      qtyPieces: TextEditingController(),
      qtyBags: TextEditingController(),
      rate: TextEditingController(
        text: rate == 0 ? '' : formatMoney(rate, withSymbol: false),
      ),
      discount: TextEditingController(),
      gstRate: TextEditingController(
        text: (product.gstRateBasisPoints / 100).toString(),
      ),
    );
  }

  final TextEditingController description;
  final TextEditingController qtyKg;
  final TextEditingController qtyPieces;
  final TextEditingController qtyBags;
  final TextEditingController rate;
  final TextEditingController discount;
  final TextEditingController gstRate;
  String productId;

  void dispose() {
    description.dispose();
    qtyKg.dispose();
    qtyPieces.dispose();
    qtyBags.dispose();
    rate.dispose();
    discount.dispose();
    gstRate.dispose();
  }
}

class _DocumentEditorDialog extends ConsumerStatefulWidget {
  const _DocumentEditorDialog({required this.type, this.existing});

  final DocumentType type;
  final TradingDocument? existing;

  @override
  ConsumerState<_DocumentEditorDialog> createState() =>
      _DocumentEditorDialogState();
}

class _DocumentEditorDialogState extends ConsumerState<_DocumentEditorDialog> {
  final _formKey = GlobalKey<FormState>();
  final _reference = TextEditingController();
  final _notes = TextEditingController();
  final List<_LineDraft> _lines = <_LineDraft>[];
  String? _partyId;
  String? _warehouseId;
  String? _originalId;
  late DateTime _date;
  late DateTime _dueDate;
  bool _saving = false;
  String? _error;

  DocumentType get _type => widget.type;
  bool get _isReturn => _type.isReturn;
  bool get _isNew => widget.existing == null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _date = existing?.date ?? DateTime.now();
    _dueDate = existing?.dueDate ?? DateTime.now();
    _partyId = existing?.partyId;
    _warehouseId = existing?.warehouseId;
    _originalId = existing?.originalDocumentId;
    _reference.text = existing?.referenceNumber ?? '';
    _notes.text = existing?.notes ?? '';
    if (existing != null) {
      for (final line in existing.lines) {
        _lines.add(_LineDraft.fromLine(line));
      }
    }
  }

  @override
  void dispose() {
    _reference.dispose();
    _notes.dispose();
    for (final line in _lines) {
      line.dispose();
    }
    super.dispose();
  }

  CompanyProfile? _company() => ref.read(companyProvider).valueOrNull;

  List<Party> _parties() {
    final parties = ref.watch(
      partiesProvider(
        _type.isPurchase ? PartyKind.supplier : PartyKind.customer,
      ),
    );
    return parties.valueOrNull ?? const <Party>[];
  }

  List<Product> _products() =>
      ref.watch(productsProvider(true)).valueOrNull ?? const <Product>[];

  List<Warehouse> _warehouses() =>
      ref.watch(warehousesProvider(false)).valueOrNull ?? const <Warehouse>[];

  List<TradingDocument> _availableOriginals() {
    final all = ref.watch(
      documentsProvider((type: null, status: DocumentStatus.approved)),
    );
    return (all.valueOrNull ?? const <TradingDocument>[])
        .where(
          (document) =>
              document.type ==
              (_type == DocumentType.purchaseReturn
                  ? DocumentType.purchase
                  : DocumentType.sale),
        )
        .toList(growable: false);
  }

  Map<String, Product> _productMap() => <String, Product>{
    for (final product in _products()) product.id: product,
  };

  DocumentCalculation? _calculate() {
    final products = _productMap();
    try {
      return calculateDocument(
        lines: _lines
            .map(
              (line) => DocumentLineInput(
                productId: line.productId,
                description: line.description.text.trim(),
                qtyKg: parseQty(line.qtyKg.text),
                qtyPieces: parseQty(line.qtyPieces.text),
                qtyBags: parseQty(line.qtyBags.text),
                ratePaise: parseMoneyPaise(line.rate.text),
                discountPaise: parseMoneyPaise(line.discount.text),
                gstRateBasisPoints:
                    ((double.tryParse(line.gstRate.text.trim()) ?? 0) * 100)
                        .round(),
              ),
            )
            .toList(growable: false),
        isInterState: _isInterState(),
        primaryUnitIndex: (productId) => products[productId]?.unit.index ?? 0,
      );
    } on Object {
      return null;
    }
  }

  bool _isInterState() {
    final company = _company();
    final party = _parties().where((party) => party.id == _partyId).firstOrNull;
    if (company == null || party == null) {
      return false;
    }
    return company.isInterState(party.stateCode);
  }

  void _addLine() {
    final products = _products();
    if (products.isEmpty) {
      setState(
        () => _error = AppLocalizations.of(
          context,
        ).t('Add a product first.', 'आधी उत्पादन जोडा.'),
      );
      return;
    }
    setState(() {
      _lines.add(_LineDraft.fromProduct(products.first));
      _error = null;
    });
  }

  void _removeLine(int index) {
    setState(() {
      _lines.removeAt(index).dispose();
    });
  }

  void _applyOriginal(String? id) {
    setState(() {
      _originalId = id;
      _error = null;
      if (id == null) {
        return;
      }
      final originals = _availableOriginals();
      final original = originals.where((doc) => doc.id == id).firstOrNull;
      if (original == null) {
        return;
      }
      _partyId = original.partyId;
      _warehouseId = original.warehouseId;
      for (final line in _lines) {
        line.dispose();
      }
      _lines
        ..clear()
        ..addAll(original.lines.map(_LineDraft.fromLine));
    });
  }

  Future<void> _save({required bool submit}) async {
    final l10n = AppLocalizations.of(context);
    if (_partyId == null) {
      setState(() => _error = l10n.t('Select a party.', 'पक्षकार निवडा.'));
      return;
    }
    if (_warehouseId == null) {
      setState(() => _error = l10n.t('Select a warehouse.', 'गोदाम निवडा.'));
      return;
    }
    if (_lines.isEmpty) {
      setState(
        () => _error = l10n.t('Add at least one line.', 'किमान एक ओळ जोडा.'),
      );
      return;
    }
    final calculation = _calculate();
    if (calculation == null) {
      setState(
        () => _error = l10n.t(
          'Check quantities, rates and GST on every line.',
          'प्रत्येक ओळीवरील परिमाण, दर आणि जीएसटी तपासा.',
        ),
      );
      return;
    }
    final existing = widget.existing;
    final actor = ref.read(currentUserProvider);
    final company = _company();
    final party = _parties().where((party) => party.id == _partyId).firstOrNull;
    final document = TradingDocument(
      id: existing?.id ?? '',
      type: _type,
      status: existing?.status ?? DocumentStatus.draft,
      documentNumber: existing?.documentNumber,
      partyId: _partyId!,
      warehouseId: _warehouseId!,
      date: _date,
      dueDate: _dueDate,
      referenceNumber: _reference.text.trim(),
      placeOfSupplyStateCode: party?.stateCode ?? company?.stateCode ?? '27',
      subtotalPaise: calculation.subtotalPaise,
      discountPaise: calculation.discountPaise,
      taxablePaise: calculation.taxablePaise,
      cgstPaise: calculation.cgstPaise,
      sgstPaise: calculation.sgstPaise,
      igstPaise: calculation.igstPaise,
      roundOffPaise: calculation.roundOffPaise,
      totalPaise: calculation.totalPaise,
      notes: _notes.text.trim(),
      originalDocumentId: _isReturn ? _originalId : null,
      createdById: existing?.createdById ?? actor.id,
      createdByName: existing?.createdByName ?? actor.name,
      approvedById: existing?.approvedById,
      approvedByName: existing?.approvedByName,
      approvedAt: existing?.approvedAt,
      cancellationReason: existing?.cancellationReason,
      createdAt: existing?.createdAt ?? DateTime.now(),
      updatedAt: DateTime.now(),
      lines: calculation.lines,
      partyName: party?.name ?? '',
      warehouseName: '',
    );

    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref
          .read(erpRepositoryProvider)
          .saveDocument(document: document, actor: actor, submit: submit);
      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } on AppFailure catch (failure) {
      setState(() => _error = failure.message);
    } on Object catch (error) {
      setState(() => _error = error.toString());
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final actor = ref.read(currentUserProvider);
    final canApprove = actor.can(
      _type.isPurchase
          ? AppPermission.approvePurchase
          : AppPermission.approveSales,
    );
    final parties = _parties();
    final warehouses = _warehouses();
    final products = _products();
    final originals = _availableOriginals();
    final calculation = _calculate();
    final company = _company();
    final selectedParty = parties
        .where((party) => party.id == _partyId)
        .firstOrNull;
    final interState =
        selectedParty != null &&
        company != null &&
        company.isInterState(selectedParty.stateCode);
    final typeLabel = l10n.documentTypeLabel(_type);

    return Dialog(
      insetPadding: EdgeInsets.all(
        MediaQuery.sizeOf(context).width < 720 ? 0 : AppSpacing.lg,
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1120, maxHeight: 940),
        child: Column(
          children: <Widget>[
            Container(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.xl,
                AppSpacing.lg,
                AppSpacing.md,
                AppSpacing.lg,
              ),
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(color: theme.colorScheme.outlineVariant),
                ),
              ),
              child: Row(
                children: <Widget>[
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(AppRadii.md),
                    ),
                    child: Icon(
                      documentIcon(_type),
                      size: 21,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          _isNew
                              ? l10n.t('New $typeLabel', 'नवीन $typeLabel')
                              : l10n.t(
                                  'Edit $typeLabel',
                                  '$typeLabel संपादित करा',
                                ),
                          style: theme.textTheme.titleLarge,
                        ),
                        Text(
                          _isNew
                              ? l10n.t(
                                  'A number is assigned only when the document is approved.',
                                  'मंजुरीनंतरच क्रमांक दिला जातो.',
                                )
                              : (widget.existing?.documentNumber ??
                                    l10n.t('Draft', 'मसुदा')),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: _saving
                        ? null
                        : () => Navigator.of(context).pop(false),
                    icon: const Icon(Icons.close_rounded),
                    tooltip: l10n.commonClose,
                  ),
                ],
              ),
            ),
            Expanded(
              child: Form(
                key: _formKey,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(AppSpacing.xl),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      if (_isReturn) ...<Widget>[
                        Text(
                          l10n.t('Original invoice *', 'मूळ इनव्हॉइस *'),
                          style: theme.textTheme.labelLarge,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        DropdownButtonFormField<String>(
                          initialValue: _originalId,
                          isExpanded: true,
                          decoration: InputDecoration(
                            hintText: l10n.t(
                              'Select the approved invoice being returned',
                              'परत केले जात असलेले मंजूर इनव्हॉइस निवडा',
                            ),
                          ),
                          items: <DropdownMenuItem<String>>[
                            for (final original in originals)
                              DropdownMenuItem<String>(
                                value: original.id,
                                child: Text(
                                  '${original.displayNumber} · ${original.partyName} · ${formatMoney(original.totalPaise)}',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                          ],
                          onChanged: _applyOriginal,
                          validator: (value) => value == null
                              ? l10n.t(
                                  'Select the original invoice.',
                                  'मूळ इनव्हॉइस निवडा.',
                                )
                              : null,
                        ),
                        const SizedBox(height: AppSpacing.lg),
                      ],
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final fields = <Widget>[
                            DropdownButtonFormField<String>(
                              key: const Key('document-party'),
                              initialValue: parties.any((p) => p.id == _partyId)
                                  ? _partyId
                                  : null,
                              isExpanded: true,
                              decoration: InputDecoration(
                                labelText: _type.isPurchase
                                    ? l10n.t('Supplier *', 'पुरवठादार *')
                                    : l10n.t('Customer *', 'ग्राहक *'),
                              ),
                              items: <DropdownMenuItem<String>>[
                                for (final party in parties)
                                  DropdownMenuItem<String>(
                                    value: party.id,
                                    child: Text(
                                      '${party.name} · ${party.code}',
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                              ],
                              onChanged: _isReturn
                                  ? null
                                  : (value) => setState(() => _partyId = value),
                              validator: (value) => value == null
                                  ? l10n.t('Select a party.', 'पक्षकार निवडा.')
                                  : null,
                            ),
                            DropdownButtonFormField<String>(
                              key: const Key('document-warehouse'),
                              initialValue:
                                  warehouses.any((w) => w.id == _warehouseId)
                                  ? _warehouseId
                                  : null,
                              isExpanded: true,
                              decoration: InputDecoration(
                                labelText: l10n.t('Warehouse *', 'गोदाम *'),
                              ),
                              items: <DropdownMenuItem<String>>[
                                for (final warehouse in warehouses)
                                  DropdownMenuItem<String>(
                                    value: warehouse.id,
                                    child: Text(warehouse.name),
                                  ),
                              ],
                              onChanged: (value) =>
                                  setState(() => _warehouseId = value),
                              validator: (value) => value == null
                                  ? l10n.t(
                                      'Select a warehouse.',
                                      'गोदाम निवडा.',
                                    )
                                  : null,
                            ),
                            DateField(
                              label: l10n.t('Date *', 'तारीख *'),
                              value: _date,
                              onChanged: (value) =>
                                  setState(() => _date = value),
                            ),
                            DateField(
                              label: l10n.t('Due date', 'देय तारीख'),
                              value: _dueDate,
                              onChanged: (value) =>
                                  setState(() => _dueDate = value),
                            ),
                            TextFormField(
                              controller: _reference,
                              decoration: InputDecoration(
                                labelText: l10n.t('Reference', 'संदर्भ'),
                              ),
                            ),
                          ];
                          if (constraints.maxWidth >= 760) {
                            return Column(
                              children: <Widget>[
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Expanded(child: fields[0]),
                                    const SizedBox(width: AppSpacing.md),
                                    Expanded(child: fields[1]),
                                  ],
                                ),
                                const SizedBox(height: AppSpacing.md),
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Expanded(child: fields[2]),
                                    const SizedBox(width: AppSpacing.md),
                                    Expanded(child: fields[3]),
                                    const SizedBox(width: AppSpacing.md),
                                    Expanded(child: fields[4]),
                                  ],
                                ),
                              ],
                            );
                          }
                          return Column(
                            children: <Widget>[
                              for (
                                var index = 0;
                                index < fields.length;
                                index++
                              )
                                Padding(
                                  padding: const EdgeInsets.only(
                                    bottom: AppSpacing.md,
                                  ),
                                  child: fields[index],
                                ),
                            ],
                          );
                        },
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      Row(
                        children: <Widget>[
                          Text(
                            l10n.t('Lines', 'ओळी'),
                            style: theme.textTheme.titleMedium,
                          ),
                          const Spacer(),
                          OutlinedButton.icon(
                            key: const Key('document-add-line'),
                            onPressed: _addLine,
                            icon: const Icon(Icons.add_rounded, size: 18),
                            label: Text(l10n.t('Add line', 'ओळ जोडा')),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      if (_lines.isEmpty)
                        AppCard(
                          color: theme.colorScheme.surfaceContainerLow,
                          showShadow: false,
                          padding: const EdgeInsets.all(AppSpacing.xl),
                          child: Text(
                            l10n.t(
                              'No lines yet. Add the first product line.',
                              'अजून ओळी नाहीत. पहिली उत्पादन ओळ जोडा.',
                            ),
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        )
                      else
                        for (var index = 0; index < _lines.length; index++)
                          Padding(
                            padding: const EdgeInsets.only(
                              bottom: AppSpacing.md,
                            ),
                            child: _LineEditor(
                              index: index,
                              line: _lines[index],
                              products: products,
                              canRemove: _lines.length > 1,
                              onProductChanged: (product) {
                                setState(() {
                                  final target = _lines[index];
                                  target.productId = product.id;
                                  if (target.gstRate.text.trim().isEmpty) {
                                    target.gstRate.text =
                                        (product.gstRateBasisPoints / 100)
                                            .toString();
                                  }
                                  final lineRate = parseMoneyPaise(
                                    target.rate.text,
                                  );
                                  if (lineRate == 0) {
                                    final defaultRate = _type.isPurchase
                                        ? product.purchaseRatePaise
                                        : product.saleRatePaise;
                                    if (defaultRate > 0) {
                                      target.rate.text = formatMoney(
                                        defaultRate,
                                        withSymbol: false,
                                      );
                                    }
                                  }
                                });
                              },
                              onRemove: () => _removeLine(index),
                              onChanged: () => setState(() {}),
                            ),
                          ),
                      const SizedBox(height: AppSpacing.md),
                      _TotalsCard(
                        calculation: calculation,
                        interState: interState,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      TextFormField(
                        controller: _notes,
                        maxLines: 2,
                        decoration: InputDecoration(
                          labelText: l10n.t('Notes', 'टिप्पणी'),
                        ),
                      ),
                      if (_error != null) ...<Widget>[
                        const SizedBox(height: AppSpacing.md),
                        Container(
                          padding: const EdgeInsets.all(AppSpacing.md),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.errorContainer,
                            borderRadius: BorderRadius.circular(AppRadii.md),
                          ),
                          child: Text(
                            _error!,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onErrorContainer,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.all(AppSpacing.lg),
              decoration: BoxDecoration(
                border: Border(
                  top: BorderSide(color: theme.colorScheme.outlineVariant),
                ),
              ),
              child: Wrap(
                alignment: WrapAlignment.end,
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: <Widget>[
                  TextButton(
                    onPressed: _saving
                        ? null
                        : () => Navigator.of(context).pop(false),
                    child: Text(l10n.commonCancel),
                  ),
                  OutlinedButton.icon(
                    key: const Key('document-save-draft'),
                    onPressed: _saving ? null : () => _save(submit: false),
                    icon: const Icon(Icons.save_outlined, size: 18),
                    label: Text(l10n.t('Save draft', 'मसुदा जतन करा')),
                  ),
                  FilledButton.icon(
                    key: const Key('document-submit'),
                    onPressed: _saving ? null : () => _save(submit: true),
                    icon: _saving
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Icon(
                            canApprove
                                ? Icons.verified_outlined
                                : Icons.send_outlined,
                            size: 18,
                          ),
                    label: Text(
                      canApprove
                          ? l10n.t('Approve and post', 'मंजूर करा आणि नोंदवा')
                          : l10n.t('Submit for approval', 'मंजुरीसाठी पाठवा'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LineEditor extends StatelessWidget {
  const _LineEditor({
    required this.index,
    required this.line,
    required this.products,
    required this.canRemove,
    required this.onProductChanged,
    required this.onRemove,
    required this.onChanged,
  });

  final int index;
  final _LineDraft line;
  final List<Product> products;
  final bool canRemove;
  final ValueChanged<Product> onProductChanged;
  final VoidCallback onRemove;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final product = products.where((p) => p.id == line.productId).firstOrNull;
    final unit = product?.unit ?? StockUnit.kg;

    return AppCard(
      showShadow: false,
      padding: const EdgeInsets.all(AppSpacing.lg),
      color: theme.colorScheme.surfaceContainerLow,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Text(
                l10n.t('Line ${index + 1}', 'ओळ ${index + 1}'),
                style: theme.textTheme.labelLarge,
              ),
              const Spacer(),
              if (canRemove)
                IconButton(
                  onPressed: onRemove,
                  icon: const Icon(Icons.delete_outline_rounded, size: 19),
                  tooltip: l10n.t('Remove line', 'ओळ काढा'),
                  visualDensity: VisualDensity.compact,
                ),
            ],
          ),
          LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth >= 760;
              final productField = DropdownButtonFormField<String>(
                initialValue: products.any((p) => p.id == line.productId)
                    ? line.productId
                    : null,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: l10n.t('Product *', 'उत्पादन *'),
                ),
                items: <DropdownMenuItem<String>>[
                  for (final product in products)
                    DropdownMenuItem<String>(
                      value: product.id,
                      child: Text(
                        '${product.name} (${l10n.unitLabel(product.unit)})',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: (value) {
                  final product = products
                      .where((p) => p.id == value)
                      .firstOrNull;
                  if (product != null) {
                    onProductChanged(product);
                  }
                },
                validator: (value) => value == null
                    ? l10n.t('Select a product.', 'उत्पादन निवडा.')
                    : null,
              );
              final descriptionField = TextFormField(
                controller: line.description,
                decoration: InputDecoration(
                  labelText: l10n.t('Description', 'वर्णन'),
                ),
                onChanged: (_) => onChanged(),
              );
              if (wide) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Expanded(flex: 3, child: productField),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(flex: 3, child: descriptionField),
                  ],
                );
              }
              return Column(
                children: <Widget>[
                  productField,
                  const SizedBox(height: AppSpacing.md),
                  descriptionField,
                ],
              );
            },
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.md,
            runSpacing: AppSpacing.md,
            children: <Widget>[
              _QtyField(
                label: l10n.t('KG', 'किलो'),
                controller: line.qtyKg,
                primary: unit == StockUnit.kg,
                onChanged: onChanged,
              ),
              _QtyField(
                label: l10n.t('Pieces', 'नग'),
                controller: line.qtyPieces,
                primary: unit == StockUnit.pieces,
                onChanged: onChanged,
              ),
              _QtyField(
                label: l10n.t('Bags', 'गोणी'),
                controller: line.qtyBags,
                primary: unit == StockUnit.bags,
                onChanged: onChanged,
              ),
              _QtyField(
                label: '${l10n.t('Rate / ', 'दर / ')}${l10n.unitLabel(unit)}',
                controller: line.rate,
                primary: true,
                onChanged: onChanged,
                money: true,
              ),
              _QtyField(
                label: l10n.t('Discount', 'सूट'),
                controller: line.discount,
                primary: false,
                onChanged: onChanged,
                money: true,
              ),
              _QtyField(
                label: l10n.t('GST %', 'जीएसटी %'),
                controller: line.gstRate,
                primary: true,
                onChanged: onChanged,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _QtyField extends StatelessWidget {
  const _QtyField({
    required this.label,
    required this.controller,
    required this.primary,
    required this.onChanged,
    this.money = false,
  });

  final String label;
  final TextEditingController controller;
  final bool primary;
  final VoidCallback onChanged;
  final bool money;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox(
      width: 128,
      child: TextFormField(
        controller: controller,
        keyboardType: TextInputType.numberWithOptions(decimal: true),
        onChanged: (_) => onChanged(),
        style: theme.textTheme.bodyMedium?.copyWith(
          fontWeight: primary ? FontWeight.w700 : FontWeight.w500,
        ),
        decoration: InputDecoration(
          labelText: label,
          isDense: true,
          filled: primary,
          fillColor: primary
              ? theme.colorScheme.primaryContainer.withValues(alpha: 0.35)
              : null,
        ),
        validator: (value) {
          final raw = value?.trim() ?? '';
          if (money) {
            if (raw.isEmpty) {
              return null;
            }
            if (tryParseMoneyPaise(raw) == null) {
              return '₹';
            }
            return null;
          }
          if (raw.isEmpty) {
            return null;
          }
          try {
            final parsed = parseQty(raw);
            if (parsed < 0) {
              return '≥ 0';
            }
          } on Object {
            return '0.00';
          }
          return null;
        },
      ),
    );
  }
}

class _TotalsCard extends StatelessWidget {
  const _TotalsCard({required this.calculation, required this.interState});

  final DocumentCalculation? calculation;
  final bool interState;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final calc = calculation;
    return AppCard(
      color: theme.colorScheme.surfaceContainerLow,
      showShadow: false,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final summary = Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              _TotalRow(
                label: l10n.t('Subtotal', 'उपबेरीज'),
                paise: calc?.subtotalPaise ?? 0,
              ),
              _TotalRow(
                label: l10n.t('Discount', 'सूट'),
                paise: calc?.discountPaise ?? 0,
              ),
              _TotalRow(
                label: l10n.t('Taxable value', 'करपात्र मूल्य'),
                paise: calc?.taxablePaise ?? 0,
              ),
              if (interState)
                _TotalRow(
                  label: l10n.t('IGST', 'आयजीएसटी'),
                  paise: calc?.igstPaise ?? 0,
                )
              else ...<Widget>[
                _TotalRow(
                  label: l10n.t('CGST', 'सीजीएसटी'),
                  paise: calc?.cgstPaise ?? 0,
                ),
                _TotalRow(
                  label: l10n.t('SGST', 'एसजीएसटी'),
                  paise: calc?.sgstPaise ?? 0,
                ),
              ],
              _TotalRow(
                label: l10n.t('Round off', 'पूर्णांकन'),
                paise: calc?.roundOffPaise ?? 0,
              ),
              const Divider(),
              _TotalRow(
                label: l10n.t('Total', 'एकूण'),
                paise: calc?.totalPaise ?? 0,
                strong: true,
              ),
            ],
          );
          return summary;
        },
      ),
    );
  }
}

class _TotalRow extends StatelessWidget {
  const _TotalRow({
    required this.label,
    required this.paise,
    this.strong = false,
  });

  final String label;
  final int paise;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Text(
              label,
              style:
                  (strong
                          ? theme.textTheme.titleMedium
                          : theme.textTheme.bodySmall)
                      ?.copyWith(
                        color: strong
                            ? theme.colorScheme.onSurface
                            : theme.colorScheme.onSurfaceVariant,
                        fontWeight: strong ? FontWeight.w800 : FontWeight.w500,
                      ),
            ),
          ),
          MoneyText(
            paise,
            size: strong ? 18 : 13,
            weight: strong ? FontWeight.w800 : FontWeight.w600,
          ),
        ],
      ),
    );
  }
}

extension<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}
