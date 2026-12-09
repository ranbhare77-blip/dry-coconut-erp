import 'package:erp_core/erp_core.dart';
import 'package:erp_ui/erp_ui.dart';
import 'package:flutter/material.dart';

import '../../../localization/app_localizations.dart';
import '../../../localization/formatters.dart';
import '../../../localization/labels.dart';
import '../../../widgets/common.dart';

Future<Product?> showProductEditor(BuildContext context, {Product? product}) {
  return showDialog<Product>(
    context: context,
    barrierDismissible: false,
    builder: (context) => _ProductEditorDialog(product: product),
  );
}

class _ProductEditorDialog extends StatefulWidget {
  const _ProductEditorDialog({this.product});

  final Product? product;

  @override
  State<_ProductEditorDialog> createState() => _ProductEditorDialogState();
}

class _ProductEditorDialogState extends State<_ProductEditorDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _code;
  late final TextEditingController _category;
  late final TextEditingController _hsn;
  late final TextEditingController _gstRate;
  late final TextEditingController _purchaseRate;
  late final TextEditingController _saleRate;
  late final TextEditingController _reorderKg;
  late final TextEditingController _reorderPieces;
  late final TextEditingController _reorderBags;
  late final TextEditingController _notes;
  late StockUnit _unit;
  late bool _isActive;

  bool get _isNew => widget.product == null;

  @override
  void initState() {
    super.initState();
    final product = widget.product;
    _name = TextEditingController(text: product?.name ?? '');
    _code = TextEditingController(text: product?.code ?? '');
    _category = TextEditingController(text: product?.category ?? '');
    _hsn = TextEditingController(text: product?.hsnCode ?? '');
    _gstRate = TextEditingController(
      text: product == null
          ? '5'
          : (product.gstRateBasisPoints / 100).toString(),
    );
    _purchaseRate = TextEditingController(
      text: product == null || product.purchaseRatePaise == 0
          ? ''
          : formatMoney(product.purchaseRatePaise, withSymbol: false),
    );
    _saleRate = TextEditingController(
      text: product == null || product.saleRatePaise == 0
          ? ''
          : formatMoney(product.saleRatePaise, withSymbol: false),
    );
    _reorderKg = TextEditingController(
      text: product == null || product.reorderKg == 0
          ? ''
          : formatQty(product.reorderKg),
    );
    _reorderPieces = TextEditingController(
      text: product == null || product.reorderPieces == 0
          ? ''
          : formatQty(product.reorderPieces),
    );
    _reorderBags = TextEditingController(
      text: product == null || product.reorderBags == 0
          ? ''
          : formatQty(product.reorderBags),
    );
    _notes = TextEditingController(text: product?.notes ?? '');
    _unit = product?.unit ?? StockUnit.kg;
    _isActive = product?.isActive ?? true;
  }

  @override
  void dispose() {
    _name.dispose();
    _code.dispose();
    _category.dispose();
    _hsn.dispose();
    _gstRate.dispose();
    _purchaseRate.dispose();
    _saleRate.dispose();
    _reorderKg.dispose();
    _reorderPieces.dispose();
    _reorderBags.dispose();
    _notes.dispose();
    super.dispose();
  }

  int _ratePaise(TextEditingController controller) {
    final raw = controller.text.trim();
    if (raw.isEmpty) {
      return 0;
    }
    final value = tryParseMoneyPaise(raw);
    if (value == null) {
      throw const FormatException('rate');
    }
    return value;
  }

  double _qty(TextEditingController controller) {
    final raw = controller.text.trim();
    if (raw.isEmpty) {
      return 0;
    }
    return parseQty(raw);
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    final l10n = AppLocalizations.of(context);
    final existing = widget.product;
    final gstPercent = double.tryParse(_gstRate.text.trim()) ?? 5;
    final product = Product(
      id: existing?.id ?? '',
      code: _code.text.trim(),
      name: _name.text.trim(),
      category: _category.text.trim(),
      hsnCode: _hsn.text.trim(),
      gstRateBasisPoints: (gstPercent * 100).round(),
      unit: _unit,
      purchaseRatePaise: _ratePaise(_purchaseRate),
      saleRatePaise: _ratePaise(_saleRate),
      reorderKg: _qty(_reorderKg),
      reorderPieces: _qty(_reorderPieces),
      reorderBags: _qty(_reorderBags),
      isActive: _isActive,
      notes: _notes.text.trim(),
      createdAt: existing?.createdAt ?? DateTime.now(),
      updatedAt: DateTime.now(),
    );
    if (product.name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.t('Enter a name.', 'नाव प्रविष्ट करा.'))),
      );
      return;
    }
    Navigator.of(context).pop(product);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Dialog(
      insetPadding: const EdgeInsets.all(AppSpacing.lg),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 760, maxHeight: 800),
        child: Column(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.xl,
                AppSpacing.lg,
                AppSpacing.md,
                AppSpacing.sm,
              ),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      _isNew
                          ? l10n.t('New product', 'नवीन उत्पादन')
                          : l10n.t('Edit product', 'उत्पादन संपादित करा'),
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                    tooltip: l10n.commonClose,
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: Form(
                key: _formKey,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(AppSpacing.xl),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      TextFormField(
                        key: const Key('product-name'),
                        controller: _name,
                        autofocus: true,
                        decoration: InputDecoration(
                          labelText: l10n.t('Name *', 'नाव *'),
                        ),
                        validator: (value) =>
                            value == null || value.trim().isEmpty
                            ? l10n.t('Enter a name.', 'नाव प्रविष्ट करा.')
                            : null,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Expanded(
                            child: TextFormField(
                              controller: _code,
                              decoration: InputDecoration(
                                labelText: l10n.t(
                                  'Code (auto if blank)',
                                  'कोड (रिकामा असल्यास स्वयंचलित)',
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: TextFormField(
                              controller: _category,
                              decoration: InputDecoration(
                                labelText: l10n.t('Category', 'श्रेणी'),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Expanded(
                            child: DropdownButtonFormField<StockUnit>(
                              initialValue: _unit,
                              decoration: InputDecoration(
                                labelText: l10n.t(
                                  'Primary unit *',
                                  'प्राथमिक एकक *',
                                ),
                              ),
                              items: <DropdownMenuItem<StockUnit>>[
                                for (final unit in StockUnit.values)
                                  DropdownMenuItem<StockUnit>(
                                    value: unit,
                                    child: Text(l10n.unitLabel(unit)),
                                  ),
                              ],
                              onChanged: (value) {
                                if (value != null) {
                                  setState(() => _unit = value);
                                }
                              },
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: TextFormField(
                              controller: _hsn,
                              keyboardType: TextInputType.number,
                              decoration: InputDecoration(
                                labelText: l10n.t('HSN code', 'एचएसएन कोड'),
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: TextFormField(
                              controller: _gstRate,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              decoration: InputDecoration(
                                labelText: l10n.t('GST %', 'जीएसटी %'),
                              ),
                              validator: (value) {
                                final parsed = double.tryParse(
                                  value?.trim() ?? '',
                                );
                                if (parsed == null ||
                                    parsed < 0 ||
                                    parsed > 100) {
                                  return l10n.t('0 to 100', '० ते १००');
                                }
                                return null;
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      Text(
                        l10n.t('Default rates', 'डीफॉल्ट दर').toUpperCase(),
                        style: AppTypography.style(
                          size: 10,
                          weight: FontWeight.w800,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                          letterSpacing: 1.1,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: TextFormField(
                              controller: _purchaseRate,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              decoration: InputDecoration(
                                labelText: l10n.t(
                                  'Purchase rate (₹)',
                                  'खरेदी दर (₹)',
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: TextFormField(
                              controller: _saleRate,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              decoration: InputDecoration(
                                labelText: l10n.t(
                                  'Sale rate (₹)',
                                  'विक्री दर (₹)',
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      Text(
                        l10n
                            .t(
                              'Low-stock alert levels (all optional)',
                              'कमी साठा सूचना पातळी (सर्व ऐच्छिक)',
                            )
                            .toUpperCase(),
                        style: AppTypography.style(
                          size: 10,
                          weight: FontWeight.w800,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                          letterSpacing: 1.1,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: TextFormField(
                              controller: _reorderKg,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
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
                              controller: _reorderPieces,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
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
                              controller: _reorderBags,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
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
                        controller: _notes,
                        maxLines: 2,
                        decoration: InputDecoration(
                          labelText: l10n.t('Notes', 'टिप्पणी'),
                        ),
                      ),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        value: _isActive,
                        onChanged: (value) => setState(() => _isActive = value),
                        title: Text(l10n.t('Active', 'सक्रिय')),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: <Widget>[
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(l10n.commonCancel),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  FilledButton.icon(
                    key: const Key('product-save'),
                    onPressed: _submit,
                    icon: const Icon(Icons.save_outlined, size: 18),
                    label: Text(l10n.t('Save product', 'उत्पादन जतन करा')),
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
