import 'package:erp_core/erp_core.dart';
import 'package:erp_ui/erp_ui.dart';
import 'package:flutter/material.dart';

import '../../../localization/app_localizations.dart';
import '../../../localization/formatters.dart';
import '../../../localization/labels.dart';
import '../../../widgets/common.dart';

Future<Party?> showPartyEditor(
  BuildContext context, {
  required PartyKind kind,
  Party? party,
}) {
  return showDialog<Party>(
    context: context,
    barrierDismissible: false,
    builder: (context) => _PartyEditorDialog(kind: kind, party: party),
  );
}

class _PartyEditorDialog extends StatefulWidget {
  const _PartyEditorDialog({required this.kind, this.party});

  final PartyKind kind;
  final Party? party;

  @override
  State<_PartyEditorDialog> createState() => _PartyEditorDialogState();
}

class _PartyEditorDialogState extends State<_PartyEditorDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _phone;
  late final TextEditingController _email;
  late final TextEditingController _gstin;
  late final TextEditingController _pan;
  late final TextEditingController _address;
  late final TextEditingController _city;
  late final TextEditingController _state;
  late final TextEditingController _stateCode;
  late final TextEditingController _pincode;
  late final TextEditingController _creditDays;
  late final TextEditingController _openingBalance;
  late final TextEditingController _notes;
  late DateTime _openingDate;
  late bool _isActive;

  bool get _isNew => widget.party == null;

  @override
  void initState() {
    super.initState();
    final party = widget.party;
    _name = TextEditingController(text: party?.name ?? '');
    _phone = TextEditingController(text: party?.phone ?? '');
    _email = TextEditingController(text: party?.email ?? '');
    _gstin = TextEditingController(text: party?.gstin ?? '');
    _pan = TextEditingController(text: party?.pan ?? '');
    _address = TextEditingController(text: party?.address ?? '');
    _city = TextEditingController(text: party?.city ?? '');
    _state = TextEditingController(text: party?.state ?? 'Maharashtra');
    _stateCode = TextEditingController(text: party?.stateCode ?? '27');
    _pincode = TextEditingController(text: party?.pincode ?? '');
    _creditDays = TextEditingController(
      text: (party?.creditDays ?? 0).toString(),
    );
    _openingBalance = TextEditingController(
      text: party == null || party.openingBalancePaise == 0
          ? ''
          : formatMoney(party.openingBalancePaise, withSymbol: false),
    );
    _notes = TextEditingController(text: party?.notes ?? '');
    _openingDate = party?.openingBalanceDate ?? DateTime.now();
    _isActive = party?.isActive ?? true;
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _email.dispose();
    _gstin.dispose();
    _pan.dispose();
    _address.dispose();
    _city.dispose();
    _state.dispose();
    _stateCode.dispose();
    _pincode.dispose();
    _creditDays.dispose();
    _openingBalance.dispose();
    _notes.dispose();
    super.dispose();
  }

  int _parseOpening() {
    final raw = _openingBalance.text.trim();
    if (raw.isEmpty) {
      return 0;
    }
    final value = tryParseMoneyPaise(raw);
    if (value == null) {
      throw const FormatException('Opening balance');
    }
    return value;
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    final l10n = AppLocalizations.of(context);
    final existing = widget.party;
    final party = Party(
      id: existing?.id ?? '',
      kind: widget.kind,
      code: existing?.code ?? '',
      name: _name.text.trim(),
      phone: _phone.text.trim(),
      email: _email.text.trim(),
      gstin: _gstin.text.trim().toUpperCase(),
      pan: _pan.text.trim().toUpperCase(),
      address: _address.text.trim(),
      city: _city.text.trim(),
      state: _state.text.trim(),
      stateCode: _stateCode.text.trim(),
      pincode: _pincode.text.trim(),
      creditDays: int.tryParse(_creditDays.text.trim()) ?? 0,
      openingBalancePaise: _isNew
          ? _parseOpening()
          : existing!.openingBalancePaise,
      openingBalanceDate: _isNew ? _openingDate : existing!.openingBalanceDate,
      isActive: _isActive,
      notes: _notes.text.trim(),
      createdAt: existing?.createdAt ?? DateTime.now(),
      updatedAt: DateTime.now(),
    );
    if (party.name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.t('Enter a name.', 'नाव प्रविष्ट करा.'))),
      );
      return;
    }
    Navigator.of(context).pop(party);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final kindLabel = l10n.partyKindLabel(widget.kind);
    final title = _isNew
        ? l10n.t('New $kindLabel', 'नवीन $kindLabel')
        : l10n.t('Edit $kindLabel', '$kindLabel संपादित करा');

    return Dialog(
      insetPadding: const EdgeInsets.all(AppSpacing.lg),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 860, maxHeight: 820),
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
                      title,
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
                      _SectionLabel(l10n.t('Identity', 'ओळख')),
                      const SizedBox(height: AppSpacing.sm),
                      TextFormField(
                        key: const Key('party-name'),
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
                      _ResponsiveRow(
                        children: <Widget>[
                          TextFormField(
                            controller: _phone,
                            keyboardType: TextInputType.phone,
                            decoration: InputDecoration(
                              labelText: l10n.t('Phone', 'फोन'),
                            ),
                          ),
                          TextFormField(
                            controller: _email,
                            keyboardType: TextInputType.emailAddress,
                            decoration: InputDecoration(
                              labelText: l10n.t('Email', 'ईमेल'),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),
                      TextFormField(
                        controller: _address,
                        maxLines: 2,
                        decoration: InputDecoration(
                          labelText: l10n.t('Address', 'पत्ता'),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      _ResponsiveRow(
                        children: <Widget>[
                          TextFormField(
                            controller: _city,
                            decoration: InputDecoration(
                              labelText: l10n.t('City', 'शहर'),
                            ),
                          ),
                          TextFormField(
                            controller: _state,
                            decoration: InputDecoration(
                              labelText: l10n.t('State *', 'राज्य *'),
                            ),
                            validator: (value) =>
                                value == null || value.trim().isEmpty
                                ? l10n.t(
                                    'Enter a state.',
                                    'राज्य प्रविष्ट करा.',
                                  )
                                : null,
                          ),
                          TextFormField(
                            controller: _stateCode,
                            keyboardType: TextInputType.number,
                            maxLength: 2,
                            decoration: InputDecoration(
                              labelText: l10n.t('State code', 'राज्य कोड'),
                              counterText: '',
                            ),
                            validator: (value) =>
                                value == null ||
                                    !RegExp(r'^\d{2}$').hasMatch(value.trim())
                                ? l10n.t('2 digits', '२ अंक')
                                : null,
                          ),
                          TextFormField(
                            controller: _pincode,
                            keyboardType: TextInputType.number,
                            maxLength: 6,
                            decoration: InputDecoration(
                              labelText: l10n.t('PIN code', 'पिन कोड'),
                              counterText: '',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      _SectionLabel(l10n.t('Tax details', 'कर तपशील')),
                      const SizedBox(height: AppSpacing.sm),
                      _ResponsiveRow(
                        children: <Widget>[
                          TextFormField(
                            controller: _gstin,
                            textCapitalization: TextCapitalization.characters,
                            maxLength: 15,
                            decoration: InputDecoration(
                              labelText: l10n.t('GSTIN', 'जीएसटीआयएन'),
                              counterText: '',
                            ),
                          ),
                          TextFormField(
                            controller: _pan,
                            textCapitalization: TextCapitalization.characters,
                            maxLength: 10,
                            decoration: InputDecoration(
                              labelText: l10n.t('PAN', 'पॅन'),
                              counterText: '',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      _SectionLabel(
                        l10n.t(
                          'Credit and opening balance',
                          'उधारी आणि प्रारंभिक शिल्लक',
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      _ResponsiveRow(
                        children: <Widget>[
                          TextFormField(
                            controller: _creditDays,
                            keyboardType: TextInputType.number,
                            decoration: InputDecoration(
                              labelText: l10n.t('Credit days', 'उधारी दिवस'),
                            ),
                          ),
                          TextFormField(
                            key: const Key('party-opening-balance'),
                            controller: _openingBalance,
                            enabled: _isNew,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: InputDecoration(
                              labelText: l10n.t(
                                'Opening balance (₹)',
                                'प्रारंभिक शिल्लक (₹)',
                              ),
                              helperText: _isNew
                                  ? null
                                  : l10n.t(
                                      'Locked after creation',
                                      'तयार केल्यानंतर बदलता येत नाही',
                                    ),
                            ),
                          ),
                          DateField(
                            label: l10n.t('Opening date', 'प्रारंभ तारीख'),
                            value: _openingDate,
                            onChanged: (value) =>
                                setState(() => _openingDate = value),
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
                      const SizedBox(height: AppSpacing.sm),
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
                    key: const Key('party-save'),
                    onPressed: _submit,
                    icon: const Icon(Icons.save_outlined, size: 18),
                    label: Text(
                      l10n.t('Save $kindLabel', '$kindLabel जतन करा'),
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

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Text(
      label.toUpperCase(),
      style: AppTypography.style(
        size: 10,
        weight: FontWeight.w800,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
        letterSpacing: 1.1,
      ),
    );
  }
}

class _ResponsiveRow extends StatelessWidget {
  const _ResponsiveRow({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 620) {
          return Column(
            children: <Widget>[
              for (var index = 0; index < children.length; index++) ...[
                children[index],
                if (index != children.length - 1)
                  const SizedBox(height: AppSpacing.md),
              ],
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            for (var index = 0; index < children.length; index++) ...[
              Expanded(child: children[index]),
              if (index != children.length - 1)
                const SizedBox(width: AppSpacing.md),
            ],
          ],
        );
      },
    );
  }
}
