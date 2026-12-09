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
import '../../../widgets/report_table.dart';
import '../../auth/application/session_controller.dart';

class InventoryPage extends ConsumerStatefulWidget {
  const InventoryPage({super.key});

  @override
  ConsumerState<InventoryPage> createState() => _InventoryPageState();
}

class _InventoryPageState extends ConsumerState<InventoryPage> {
  final _search = TextEditingController();
  String? _warehouseId;
  String _query = '';
  bool _showMovements = false;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _adjust() async {
    final request = await showDialog<StockAdjustmentRequest>(
      context: context,
      barrierDismissible: false,
      builder: (context) => const _AdjustmentDialog(),
    );
    if (request == null || !mounted) {
      return;
    }
    final actor = ref.read(currentUserProvider);
    await runAction(
      context,
      () => ref
          .read(erpRepositoryProvider)
          .adjustStock(
            productId: request.productId,
            warehouseId: request.warehouseId,
            qtyKg: request.qtyKg,
            qtyPieces: request.qtyPieces,
            qtyBags: request.qtyBags,
            increase: request.increase,
            valuePaise: request.valuePaise,
            reason: request.reason,
            opening: request.opening,
            actor: actor,
          ),
      success: AppLocalizations.of(
        context,
      ).t('Stock adjustment posted.', 'साठा दुरुस्ती नोंद झाली.'),
    );
    if (mounted) {
      ref.invalidate(stockProvider(_warehouseId));
      ref.invalidate(
        stockMovementsProvider((productId: null, warehouseId: _warehouseId)),
      );
      ref.invalidate(dashboardProvider);
      ref.invalidate(trialBalanceProvider);
      ref.invalidate(balanceSheetProvider);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final warehouses =
        ref.watch(warehousesProvider(true)).valueOrNull ?? const <Warehouse>[];
    final stock = ref.watch(stockProvider(_warehouseId));
    final movements = ref.watch(
      stockMovementsProvider((productId: null, warehouseId: _warehouseId)),
    );
    final canManage = ref.watch(canProvider(AppPermission.manageStock));

    return SingleChildScrollView(
      key: const Key('inventory-page'),
      padding: context.pagePadding,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1320),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              PageHeader(
                eyebrow: l10n.t('Stock control', 'साठा नियंत्रण'),
                title: l10n.navInventory,
                subtitle: l10n.t(
                  'Live stock by product and warehouse. KG, pieces and bags '
                      'remain independent; valuation uses weighted average cost.',
                  'उत्पादन आणि गोदामानुसार प्रत्यक्ष साठा. किलो, नग आणि गोणी स्वतंत्र '
                      'राहतात; मूल्यांकन भारित सरासरी किमतीने होते.',
                ),
                actions: <Widget>[
                  OutlinedButton.icon(
                    onPressed: () =>
                        setState(() => _showMovements = !_showMovements),
                    icon: Icon(
                      _showMovements
                          ? Icons.inventory_2_outlined
                          : Icons.swap_vert_rounded,
                      size: 18,
                    ),
                    label: Text(
                      _showMovements
                          ? l10n.t('Stock balances', 'साठा शिल्लक')
                          : l10n.t('Stock movements', 'साठा हालचाली'),
                    ),
                  ),
                  if (canManage)
                    FilledButton.icon(
                      key: const Key('stock-adjust'),
                      onPressed: _adjust,
                      icon: const Icon(Icons.tune_rounded, size: 18),
                      label: Text(l10n.t('Adjust stock', 'साठा दुरुस्ती')),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.xl),
              AppCard(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final search = SearchField(
                      controller: _search,
                      hint: l10n.t(
                        'Search product or warehouse',
                        'उत्पादन किंवा गोदाम शोधा',
                      ),
                      onChanged: (value) =>
                          setState(() => _query = value.trim().toLowerCase()),
                    );
                    final filter = DropdownButtonFormField<String?>(
                      initialValue: _warehouseId,
                      decoration: InputDecoration(
                        labelText: l10n.t('Warehouse', 'गोदाम'),
                      ),
                      items: <DropdownMenuItem<String?>>[
                        DropdownMenuItem<String?>(
                          value: null,
                          child: Text(l10n.commonAll),
                        ),
                        for (final warehouse in warehouses)
                          DropdownMenuItem<String?>(
                            value: warehouse.id,
                            child: Text(warehouse.name),
                          ),
                      ],
                      onChanged: (value) =>
                          setState(() => _warehouseId = value),
                    );
                    if (constraints.maxWidth >= 720) {
                      return Row(
                        children: <Widget>[
                          Expanded(child: search),
                          const SizedBox(width: AppSpacing.md),
                          SizedBox(width: 240, child: filter),
                        ],
                      );
                    }
                    return Column(
                      children: <Widget>[
                        search,
                        const SizedBox(height: AppSpacing.md),
                        filter,
                      ],
                    );
                  },
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              if (_showMovements)
                AppCard(
                  padding: EdgeInsets.zero,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Padding(
                        padding: const EdgeInsets.all(AppSpacing.xl),
                        child: SectionHeader(
                          title: l10n.t('Stock ledger', 'साठा खतावणी'),
                          subtitle: l10n.t(
                            'Every approved document and adjustment, newest first.',
                            'प्रत्येक मंजूर कागदपत्र आणि दुरुस्ती, नवीनतम आधी.',
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.lg,
                        ),
                        child: AsyncPanel<List<StockMovement>>(
                          value: movements,
                          onRetry: () => ref.invalidate(
                            stockMovementsProvider((
                              productId: null,
                              warehouseId: _warehouseId,
                            )),
                          ),
                          builder: (rows) {
                            final filtered = rows
                                .where((movement) {
                                  if (_query.isEmpty) {
                                    return true;
                                  }
                                  return movement.productName
                                          .toLowerCase()
                                          .contains(_query) ||
                                      movement.warehouseName
                                          .toLowerCase()
                                          .contains(_query) ||
                                      movement.sourceNumber
                                          .toLowerCase()
                                          .contains(_query);
                                })
                                .toList(growable: false);
                            return Padding(
                              padding: const EdgeInsets.only(
                                bottom: AppSpacing.lg,
                              ),
                              child: ReportTable(
                                minWidth: 860,
                                emptyMessage: l10n.t(
                                  'No stock movements yet.',
                                  'अजून साठा हालचाली नाहीत.',
                                ),
                                columns: const <ReportColumn>[
                                  ReportColumn('Date', flex: 1.2),
                                  ReportColumn('Product', flex: 2.4),
                                  ReportColumn('Warehouse', flex: 1.6),
                                  ReportColumn('In / out', flex: 1),
                                  ReportColumn('KG', flex: 1, numeric: true),
                                  ReportColumn(
                                    'Pieces',
                                    flex: 1,
                                    numeric: true,
                                  ),
                                  ReportColumn('Bags', flex: 1, numeric: true),
                                  ReportColumn(
                                    'Value',
                                    flex: 1.3,
                                    numeric: true,
                                  ),
                                  ReportColumn('Source', flex: 1.7),
                                ],
                                rows: <List<Widget>>[
                                  for (final movement in filtered)
                                    <Widget>[
                                      Text(formatDate(movement.date)),
                                      Text(movement.productName),
                                      Text(movement.warehouseName),
                                      AppBadge(
                                        label: movement.increase
                                            ? l10n.t('In', 'आवक')
                                            : l10n.t('Out', 'जावक'),
                                        tone: movement.increase
                                            ? AppBadgeTone.success
                                            : AppBadgeTone.warning,
                                      ),
                                      Text(formatQty(movement.qtyKg)),
                                      Text(formatQty(movement.qtyPieces)),
                                      Text(formatQty(movement.qtyBags)),
                                      Text(formatMoney(movement.valuePaise)),
                                      Text(
                                        movement.sourceNumber,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                )
              else
                AppCard(
                  padding: EdgeInsets.zero,
                  child: AsyncPanel<List<StockBalance>>(
                    value: stock,
                    onRetry: () => ref.invalidate(stockProvider(_warehouseId)),
                    builder: (rows) {
                      final filtered = rows
                          .where((row) {
                            if (_query.isEmpty) {
                              return true;
                            }
                            return row.productName.toLowerCase().contains(
                                  _query,
                                ) ||
                                row.productCode.toLowerCase().contains(
                                  _query,
                                ) ||
                                row.warehouseName.toLowerCase().contains(
                                  _query,
                                );
                          })
                          .toList(growable: false);
                      final totalValue = filtered.fold(
                        0,
                        (total, row) => total + row.valuePaise,
                      );
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          Padding(
                            padding: const EdgeInsets.all(AppSpacing.xl),
                            child: SectionHeader(
                              title: l10n.t('Stock balances', 'साठा शिल्लक'),
                              subtitle: l10n.t(
                                '${filtered.length} product positions · '
                                    '${formatMoney(totalValue)} at cost',
                                '${filtered.length} उत्पादन स्थिती · '
                                    'किमतीत ${formatMoney(totalValue)}',
                              ),
                              trailing: const AppBadge(
                                label: 'Weighted average',
                                tone: AppBadgeTone.info,
                              ),
                            ),
                          ),
                          const Divider(height: 1),
                          Padding(
                            padding: const EdgeInsets.all(AppSpacing.lg),
                            child: ReportTable(
                              minWidth: 940,
                              emptyMessage: l10n.t(
                                'No stock yet. Record a purchase or an opening stock adjustment.',
                                'अजून साठा नाही. खरेदी किंवा प्रारंभिक साठा दुरुस्ती नोंदवा.',
                              ),
                              columns: const <ReportColumn>[
                                ReportColumn('Product', flex: 2.6),
                                ReportColumn('Warehouse', flex: 1.6),
                                ReportColumn('KG', flex: 1.1, numeric: true),
                                ReportColumn(
                                  'Pieces',
                                  flex: 1.1,
                                  numeric: true,
                                ),
                                ReportColumn('Bags', flex: 1.1, numeric: true),
                                ReportColumn('Unit', flex: 1),
                                ReportColumn('Value', flex: 1.4, numeric: true),
                                ReportColumn('Status', flex: 1.1),
                              ],
                              rows: <List<Widget>>[
                                for (final row in filtered)
                                  <Widget>[
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: <Widget>[
                                        Text(
                                          row.productName,
                                          style: theme.textTheme.bodySmall
                                              ?.copyWith(
                                                fontWeight: FontWeight.w700,
                                              ),
                                        ),
                                        Text(
                                          row.productCode,
                                          style: theme.textTheme.bodySmall
                                              ?.copyWith(
                                                color: theme
                                                    .colorScheme
                                                    .onSurfaceVariant,
                                              ),
                                        ),
                                      ],
                                    ),
                                    Text(row.warehouseName),
                                    Text(formatQty(row.qtyKg)),
                                    Text(formatQty(row.qtyPieces)),
                                    Text(formatQty(row.qtyBags)),
                                    Text(l10n.unitLabel(row.unit)),
                                    Text(formatMoney(row.valuePaise)),
                                    AppBadge(
                                      label: row.isLow
                                          ? l10n.t('Low', 'कमी')
                                          : l10n.t('In stock', 'साठ्यात'),
                                      tone: row.isLow
                                          ? AppBadgeTone.danger
                                          : AppBadgeTone.success,
                                    ),
                                  ],
                              ],
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

final class StockAdjustmentRequest {
  const StockAdjustmentRequest({
    required this.productId,
    required this.warehouseId,
    required this.qtyKg,
    required this.qtyPieces,
    required this.qtyBags,
    required this.increase,
    required this.valuePaise,
    required this.reason,
    required this.opening,
  });

  final String productId;
  final String warehouseId;
  final double qtyKg;
  final double qtyPieces;
  final double qtyBags;
  final bool increase;
  final int valuePaise;
  final String reason;
  final bool opening;
}

class _AdjustmentDialog extends ConsumerStatefulWidget {
  const _AdjustmentDialog();

  @override
  ConsumerState<_AdjustmentDialog> createState() => _AdjustmentDialogState();
}

class _AdjustmentDialogState extends ConsumerState<_AdjustmentDialog> {
  final _formKey = GlobalKey<FormState>();
  final _kg = TextEditingController();
  final _pieces = TextEditingController();
  final _bags = TextEditingController();
  final _value = TextEditingController();
  final _reason = TextEditingController();
  String? _productId;
  String? _warehouseId;
  bool _increase = true;
  bool _opening = false;

  @override
  void dispose() {
    _kg.dispose();
    _pieces.dispose();
    _bags.dispose();
    _value.dispose();
    _reason.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    if (_productId == null || _warehouseId == null) {
      return;
    }
    final l10n = AppLocalizations.of(context);
    final kg = _kg.text.trim().isEmpty ? 0.0 : parseQty(_kg.text);
    final pieces = _pieces.text.trim().isEmpty ? 0.0 : parseQty(_pieces.text);
    final bags = _bags.text.trim().isEmpty ? 0.0 : parseQty(_bags.text);
    if (kg == 0 && pieces == 0 && bags == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            l10n.t(
              'Enter at least one quantity.',
              'किमान एक परिमाण प्रविष्ट करा.',
            ),
          ),
        ),
      );
      return;
    }
    final value = _value.text.trim().isEmpty ? 0 : parseMoneyPaise(_value.text);
    Navigator.of(context).pop(
      StockAdjustmentRequest(
        productId: _productId!,
        warehouseId: _warehouseId!,
        qtyKg: kg,
        qtyPieces: pieces,
        qtyBags: bags,
        increase: _increase,
        valuePaise: value,
        reason: _reason.text.trim(),
        opening: _opening && _increase,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final products =
        ref.watch(productsProvider(true)).valueOrNull ?? const <Product>[];
    final warehouses =
        ref.watch(warehousesProvider(false)).valueOrNull ?? const <Warehouse>[];

    return AlertDialog(
      title: Text(l10n.t('Adjust stock', 'साठा दुरुस्ती')),
      content: SizedBox(
        width: 620,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                DropdownButtonFormField<String>(
                  key: const Key('adjust-product'),
                  initialValue: _productId,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: l10n.t('Product *', 'उत्पादन *'),
                  ),
                  items: <DropdownMenuItem<String>>[
                    for (final product in products)
                      DropdownMenuItem<String>(
                        value: product.id,
                        child: Text(
                          '${product.name} · ${l10n.unitLabel(product.unit)}',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: (value) => setState(() => _productId = value),
                  validator: (value) => value == null
                      ? l10n.t('Select a product.', 'उत्पादन निवडा.')
                      : null,
                ),
                const SizedBox(height: AppSpacing.md),
                DropdownButtonFormField<String>(
                  key: const Key('adjust-warehouse'),
                  initialValue: _warehouseId,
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
                  onChanged: (value) => setState(() => _warehouseId = value),
                  validator: (value) => value == null
                      ? l10n.t('Select a warehouse.', 'गोदाम निवडा.')
                      : null,
                ),
                const SizedBox(height: AppSpacing.md),
                SegmentedButton<bool>(
                  segments: <ButtonSegment<bool>>[
                    ButtonSegment<bool>(
                      value: true,
                      label: Text(l10n.t('Increase', 'वाढ')),
                      icon: const Icon(Icons.add_rounded, size: 16),
                    ),
                    ButtonSegment<bool>(
                      value: false,
                      label: Text(l10n.t('Decrease', 'घट')),
                      icon: const Icon(Icons.remove_rounded, size: 16),
                    ),
                  ],
                  selected: <bool>{_increase},
                  onSelectionChanged: (value) => setState(() {
                    _increase = value.first;
                    if (!_increase) {
                      _opening = false;
                    }
                  }),
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: TextFormField(
                        controller: _kg,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: InputDecoration(
                          labelText: l10n.t('KG', 'किलो'),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: TextFormField(
                        controller: _pieces,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: InputDecoration(
                          labelText: l10n.t('Pieces', 'नग'),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: TextFormField(
                        controller: _bags,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: InputDecoration(
                          labelText: l10n.t('Bags', 'गोणी'),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                TextFormField(
                  controller: _value,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    labelText: l10n.t('Value (₹)', 'मूल्य (₹)'),
                    helperText: _increase
                        ? l10n.t(
                            'Book value of the increase. Leave blank to use average cost.',
                            'वाढीचे पुस्तकी मूल्य. रिकामे ठेवल्यास सरासरी किंमत वापरली जाईल.',
                          )
                        : l10n.t(
                            'A decrease is valued at weighted average cost.',
                            'घट भारित सरासरी किमतीने मोजली जाते.',
                          ),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return null;
                    }
                    return tryParseMoneyPaise(value) == null
                        ? l10n.t('Invalid amount', 'अवैध रक्कम')
                        : null;
                  },
                ),
                const SizedBox(height: AppSpacing.md),
                TextFormField(
                  key: const Key('adjust-reason'),
                  controller: _reason,
                  maxLines: 2,
                  decoration: InputDecoration(
                    labelText: l10n.t('Reason *', 'कारण *'),
                  ),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? l10n.t('Enter a reason.', 'कारण प्रविष्ट करा.')
                      : null,
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _opening,
                  onChanged: _increase
                      ? (value) => setState(() => _opening = value)
                      : null,
                  title: Text(l10n.t('Opening stock', 'प्रारंभिक साठा')),
                  subtitle: Text(
                    l10n.t(
                      'Posts against Opening Balance Equity instead of Stock Adjustment.',
                      'साठा दुरुस्तीऐवजी प्रारंभिक शिल्लक भांडवलाशी नोंद होते.',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.commonCancel),
        ),
        FilledButton.icon(
          key: const Key('adjust-save'),
          onPressed: _submit,
          icon: const Icon(Icons.save_outlined, size: 18),
          label: Text(l10n.t('Post adjustment', 'दुरुस्ती नोंदवा')),
        ),
      ],
    );
  }
}
