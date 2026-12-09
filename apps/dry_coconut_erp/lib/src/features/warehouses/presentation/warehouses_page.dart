import 'package:erp_core/erp_core.dart';
import 'package:erp_ui/erp_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/data_providers.dart';
import '../../../core/repository/repository_provider.dart';
import '../../../localization/app_localizations.dart';
import '../../../widgets/common.dart';
import '../../auth/application/session_controller.dart';

class WarehousesPage extends ConsumerWidget {
  const WarehousesPage({super.key});

  Future<void> _openEditor(
    BuildContext context,
    WidgetRef ref, {
    Warehouse? warehouse,
  }) async {
    final result = await showDialog<Warehouse>(
      context: context,
      barrierDismissible: false,
      builder: (context) => _WarehouseDialog(warehouse: warehouse),
    );
    if (result == null || !context.mounted) {
      return;
    }
    final actor = ref.read(currentUserProvider);
    await runAction(
      context,
      () => ref
          .read(erpRepositoryProvider)
          .saveWarehouse(warehouse: result, actor: actor),
      success: AppLocalizations.of(
        context,
      ).t('Warehouse saved.', 'गोदाम जतन झाले.'),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final warehouses = ref.watch(warehousesProvider(true));
    final canManage = ref.watch(canProvider(AppPermission.manageMasters));

    return AsyncPanel<List<Warehouse>>(
      value: warehouses,
      onRetry: () => ref.invalidate(warehousesProvider(true)),
      builder: (rows) {
        return SingleChildScrollView(
          key: const Key('warehouses-page'),
          padding: context.pagePadding,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1100),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  PageHeader(
                    eyebrow: l10n.t('Masters', 'मास्टर्स'),
                    title: l10n.t('Warehouses', 'गोदामे'),
                    subtitle: l10n.t(
                      'Stock is tracked per warehouse. One active warehouse is the default for new documents.',
                      'साठा प्रत्येक गोदामासाठी स्वतंत्र ठेवला जातो. नवीन बिलांसाठी एक सक्रिय गोदाम डीफॉल्ट असते.',
                    ),
                    actions: <Widget>[
                      if (canManage)
                        FilledButton.icon(
                          key: const Key('add-warehouse'),
                          onPressed: () => _openEditor(context, ref),
                          icon: const Icon(Icons.add_rounded, size: 18),
                          label: Text(l10n.t('New warehouse', 'नवीन गोदाम')),
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  AppCard(
                    padding: EdgeInsets.zero,
                    child: rows.isEmpty
                        ? EmptyState(
                            icon: Icons.warehouse_outlined,
                            title: l10n.t(
                              'No warehouses yet',
                              'अजून गोदामे नाहीत',
                            ),
                            message: l10n.t(
                              'Add a godown or storage location.',
                              'गोदाम किंवा साठवण जागा जोडा.',
                            ),
                          )
                        : Column(
                            children: <Widget>[
                              for (var index = 0; index < rows.length; index++)
                                ListTile(
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: AppSpacing.lg,
                                    vertical: AppSpacing.xs,
                                  ),
                                  leading: CircleAvatar(
                                    backgroundColor: Theme.of(
                                      context,
                                    ).colorScheme.primaryContainer,
                                    child: Icon(
                                      Icons.warehouse_outlined,
                                      size: 19,
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.primary,
                                    ),
                                  ),
                                  title: Row(
                                    children: <Widget>[
                                      Flexible(child: Text(rows[index].name)),
                                      if (rows[index].isDefault) ...<Widget>[
                                        const SizedBox(width: AppSpacing.sm),
                                        AppBadge(
                                          label: l10n.t('Default', 'डीफॉल्ट'),
                                          tone: AppBadgeTone.orange,
                                        ),
                                      ],
                                      if (!rows[index].isActive) ...<Widget>[
                                        const SizedBox(width: AppSpacing.sm),
                                        AppBadge(
                                          label: l10n.t(
                                            'Inactive',
                                            'निष्क्रिय',
                                          ),
                                          tone: AppBadgeTone.neutral,
                                        ),
                                      ],
                                    ],
                                  ),
                                  subtitle: Text(
                                    <String>[
                                      rows[index].code,
                                      if (rows[index].address.isNotEmpty)
                                        rows[index].address,
                                    ].join(' · '),
                                  ),
                                  trailing: canManage
                                      ? IconButton(
                                          tooltip: l10n.t(
                                            'Edit',
                                            'संपादित करा',
                                          ),
                                          onPressed: () => _openEditor(
                                            context,
                                            ref,
                                            warehouse: rows[index],
                                          ),
                                          icon: const Icon(
                                            Icons.edit_outlined,
                                            size: 19,
                                          ),
                                        )
                                      : null,
                                ),
                            ],
                          ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _WarehouseDialog extends StatefulWidget {
  const _WarehouseDialog({this.warehouse});

  final Warehouse? warehouse;

  @override
  State<_WarehouseDialog> createState() => _WarehouseDialogState();
}

class _WarehouseDialogState extends State<_WarehouseDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _code;
  late final TextEditingController _address;
  late bool _isDefault;
  late bool _isActive;

  bool get _isNew => widget.warehouse == null;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.warehouse?.name ?? '');
    _code = TextEditingController(text: widget.warehouse?.code ?? '');
    _address = TextEditingController(text: widget.warehouse?.address ?? '');
    _isDefault = widget.warehouse?.isDefault ?? false;
    _isActive = widget.warehouse?.isActive ?? true;
  }

  @override
  void dispose() {
    _name.dispose();
    _code.dispose();
    _address.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    final existing = widget.warehouse;
    Navigator.of(context).pop(
      Warehouse(
        id: existing?.id ?? '',
        code: _code.text.trim().toUpperCase(),
        name: _name.text.trim(),
        address: _address.text.trim(),
        isDefault: _isDefault,
        isActive: _isActive,
        createdAt: existing?.createdAt ?? DateTime.now(),
        updatedAt: DateTime.now(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(
        _isNew
            ? l10n.t('New warehouse', 'नवीन गोदाम')
            : l10n.t('Edit warehouse', 'गोदाम संपादित करा'),
      ),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              TextFormField(
                key: const Key('warehouse-name'),
                controller: _name,
                autofocus: true,
                decoration: InputDecoration(
                  labelText: l10n.t('Name *', 'नाव *'),
                ),
                validator: (value) => value == null || value.trim().isEmpty
                    ? l10n.t('Enter a name.', 'नाव प्रविष्ट करा.')
                    : null,
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: _code,
                decoration: InputDecoration(
                  labelText: l10n.t(
                    'Code (auto if blank)',
                    'कोड (रिकामा असल्यास स्वयंचलित)',
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: _address,
                maxLines: 2,
                decoration: InputDecoration(
                  labelText: l10n.t('Address', 'पत्ता'),
                ),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: _isDefault,
                onChanged: (value) => setState(() => _isDefault = value),
                title: Text(l10n.t('Default warehouse', 'डीफॉल्ट गोदाम')),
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
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.commonCancel),
        ),
        FilledButton(
          key: const Key('warehouse-save'),
          onPressed: _submit,
          child: Text(l10n.t('Save', 'जतन करा')),
        ),
      ],
    );
  }
}
