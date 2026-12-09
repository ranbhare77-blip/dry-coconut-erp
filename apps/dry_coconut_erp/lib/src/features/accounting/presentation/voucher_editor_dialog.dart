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

/// Opens the receipt, payment or expense editor and returns true after a save.
Future<bool?> showVoucherEditor(
  BuildContext context, {
  required VoucherType type,
  Voucher? existing,
}) {
  return showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (context) => _VoucherEditorDialog(type: type, existing: existing),
  );
}

class _VoucherEditorDialog extends ConsumerStatefulWidget {
  const _VoucherEditorDialog({required this.type, this.existing});

  final VoucherType type;
  final Voucher? existing;

  @override
  ConsumerState<_VoucherEditorDialog> createState() =>
      _VoucherEditorDialogState();
}

class _VoucherEditorDialogState extends ConsumerState<_VoucherEditorDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _amount;
  late final TextEditingController _gst;
  late final TextEditingController _reference;
  late final TextEditingController _category;
  late final TextEditingController _notes;
  late DateTime _date;
  String? _partyId;
  String? _accountId;
  String? _expenseAccountId;
  String _mode = 'Cash';
  bool _saving = false;

  static const List<String> _modes = <String>[
    'Cash',
    'UPI',
    'Bank transfer',
    'Cheque',
    'Card',
  ];

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _amount = TextEditingController(
      text: existing == null || existing.amountPaise == 0
          ? ''
          : (existing.amountPaise / 100).toStringAsFixed(2),
    );
    _gst = TextEditingController(
      text: existing == null || existing.gstPaise == 0
          ? ''
          : (existing.gstPaise / 100).toStringAsFixed(2),
    );
    _reference = TextEditingController(text: existing?.reference ?? '');
    _category = TextEditingController(text: existing?.category ?? '');
    _notes = TextEditingController(text: existing?.notes ?? '');
    _date = existing?.date ?? DateTime.now();
    _partyId = existing?.partyId;
    _accountId = existing?.accountId;
    _expenseAccountId = existing?.expenseAccountId;
    _mode = _modes.contains(existing?.mode) ? existing!.mode : _modes.first;
  }

  @override
  void dispose() {
    _amount.dispose();
    _gst.dispose();
    _reference.dispose();
    _category.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _save({required bool submit}) async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    final l10n = AppLocalizations.of(context);
    if (_partyId == null && widget.type != VoucherType.expense) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.type == VoucherType.receipt
                ? l10n.t('Select a customer.', 'ग्राहक निवडा.')
                : l10n.t('Select a supplier.', 'पुरवठादार निवडा.'),
          ),
        ),
      );
      return;
    }
    if (_accountId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            l10n.t(
              'Select a cash or bank account.',
              'रोख किंवा बँक खाते निवडा.',
            ),
          ),
        ),
      );
      return;
    }
    if (widget.type == VoucherType.expense && _expenseAccountId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            l10n.t('Select an expense account.', 'खर्च खाते निवडा.'),
          ),
        ),
      );
      return;
    }
    final actor = ref.read(currentUserProvider);
    final existing = widget.existing;
    final now = DateTime.now();
    final voucher = Voucher(
      id: existing?.id ?? '',
      type: widget.type,
      status: existing?.status ?? VoucherStatus.draft,
      voucherNumber: existing?.voucherNumber,
      partyId: _partyId,
      accountId: _accountId!,
      expenseAccountId: widget.type == VoucherType.expense
          ? _expenseAccountId
          : null,
      date: _date,
      amountPaise: parseMoneyPaise(_amount.text),
      gstPaise: widget.type == VoucherType.expense
          ? (_gst.text.trim().isEmpty ? 0 : parseMoneyPaise(_gst.text))
          : 0,
      mode: _mode,
      reference: _reference.text.trim(),
      category: _category.text.trim(),
      notes: _notes.text.trim(),
      createdById: existing?.createdById ?? actor.id,
      createdByName: existing?.createdByName ?? actor.name,
      approvedById: existing?.approvedById,
      approvedByName: existing?.approvedByName,
      approvedAt: existing?.approvedAt,
      cancellationReason: existing?.cancellationReason,
      createdAt: existing?.createdAt ?? now,
      updatedAt: now,
      allocations: existing?.allocations ?? const <VoucherAllocation>[],
      partyName: existing?.partyName ?? '',
      accountName: existing?.accountName ?? '',
      expenseAccountName: existing?.expenseAccountName ?? '',
    );

    setState(() => _saving = true);
    try {
      await ref
          .read(erpRepositoryProvider)
          .saveVoucher(voucher: voucher, actor: actor, submit: submit);
      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } on AppFailure catch (failure) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(failure.message),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    } on Object catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              l10n.t('Could not save: $error', 'जतन होऊ शकले नाही: $error'),
            ),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final type = widget.type;
    final parties =
        ref
            .watch(
              partiesProvider(
                type == VoucherType.receipt
                    ? PartyKind.customer
                    : PartyKind.supplier,
              ),
            )
            .valueOrNull ??
        const <Party>[];
    final accounts =
        ref.watch(accountsProvider(false)).valueOrNull ?? const <Account>[];
    final treasury = accounts
        .where((account) => account.isTreasury && account.isActive)
        .toList(growable: false);
    final expenses = accounts
        .where(
          (account) => account.type == AccountType.expense && account.isActive,
        )
        .toList(growable: false);
    final canApprove = ref.watch(canProvider(AppPermission.manageApprovals));
    final title = type == VoucherType.receipt
        ? l10n.t('New receipt', 'नवीन जमा')
        : type == VoucherType.payment
        ? l10n.t('New payment', 'नवीन देयक')
        : l10n.t('New expense', 'नवीन खर्च');

    return AlertDialog(
      title: Text(
        widget.existing == null ? title : l10n.voucherTypeLabel(type),
      ),
      content: SizedBox(
        width: 660,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                if (type == VoucherType.expense)
                  DropdownButtonFormField<String>(
                    key: const Key('voucher-expense-account'),
                    initialValue: _expenseAccountId,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: l10n.t('Expense account *', 'खर्च खाते *'),
                    ),
                    items: <DropdownMenuItem<String>>[
                      for (final account in expenses)
                        DropdownMenuItem<String>(
                          value: account.id,
                          child: Text(
                            '${account.name} · ${account.code}',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: (value) =>
                        setState(() => _expenseAccountId = value),
                  )
                else
                  DropdownButtonFormField<String>(
                    key: const Key('voucher-party'),
                    initialValue: _partyId,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: type == VoucherType.receipt
                          ? l10n.t('Customer *', 'ग्राहक *')
                          : l10n.t('Supplier *', 'पुरवठादार *'),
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
                    onChanged: (value) => setState(() => _partyId = value),
                  ),
                const SizedBox(height: AppSpacing.md),
                DropdownButtonFormField<String>(
                  key: const Key('voucher-account'),
                  initialValue: _accountId,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: type == VoucherType.receipt
                        ? l10n.t('Received into *', 'जमा होणारे खाते *')
                        : l10n.t('Paid from *', 'देय होणारे खाते *'),
                  ),
                  items: <DropdownMenuItem<String>>[
                    for (final account in treasury)
                      DropdownMenuItem<String>(
                        value: account.id,
                        child: Text(
                          '${account.name} · ${account.code}',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: (value) => setState(() => _accountId = value),
                ),
                const SizedBox(height: AppSpacing.md),
                DateField(
                  label: l10n.t('Date', 'तारीख'),
                  value: _date,
                  onChanged: (value) => setState(() => _date = value),
                ),
                const SizedBox(height: AppSpacing.md),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final amount = TextFormField(
                      key: const Key('voucher-amount'),
                      controller: _amount,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: InputDecoration(
                        labelText: type == VoucherType.expense
                            ? l10n.t(
                                'Total amount (incl. GST) *',
                                'एकूण रक्कम (जीएसटीसह) *',
                              )
                            : l10n.t('Amount *', 'रक्कम *'),
                      ),
                      validator: (value) {
                        final paise = tryParseMoneyPaise(value ?? '');
                        if (paise == null || paise <= 0) {
                          return l10n.t(
                            'Enter an amount.',
                            'रक्कम प्रविष्ट करा.',
                          );
                        }
                        return null;
                      },
                    );
                    final gst = type == VoucherType.expense
                        ? TextFormField(
                            controller: _gst,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: InputDecoration(
                              labelText: l10n.t('GST portion', 'जीएसटी भाग'),
                              helperText: l10n.t(
                                'Posted to input GST credit.',
                                'आदान जीएसटी जमा खात्यात नोंद.',
                              ),
                            ),
                            validator: (value) {
                              final paise = tryParseMoneyPaise(value ?? '');
                              if (paise == null || paise < 0) {
                                return l10n.t(
                                  'Invalid GST amount.',
                                  'अवैध जीएसटी रक्कम.',
                                );
                              }
                              return null;
                            },
                          )
                        : null;
                    if (constraints.maxWidth >= 520) {
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Expanded(child: amount),
                          if (gst != null) ...<Widget>[
                            const SizedBox(width: AppSpacing.md),
                            Expanded(child: gst),
                          ],
                        ],
                      );
                    }
                    return Column(
                      children: <Widget>[
                        amount,
                        if (gst != null) ...<Widget>[
                          const SizedBox(height: AppSpacing.md),
                          gst,
                        ],
                      ],
                    );
                  },
                ),
                const SizedBox(height: AppSpacing.md),
                DropdownButtonFormField<String>(
                  initialValue: _mode,
                  decoration: InputDecoration(
                    labelText: l10n.t('Payment mode', 'देयक पद्धत'),
                  ),
                  items: <DropdownMenuItem<String>>[
                    for (final mode in _modes)
                      DropdownMenuItem<String>(value: mode, child: Text(mode)),
                  ],
                  onChanged: (value) =>
                      setState(() => _mode = value ?? _modes.first),
                ),
                const SizedBox(height: AppSpacing.md),
                TextFormField(
                  controller: _reference,
                  decoration: InputDecoration(
                    labelText: l10n.t(
                      'Reference / instrument no.',
                      'संदर्भ / धनादेश क्रमांक',
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                TextFormField(
                  controller: _category,
                  decoration: InputDecoration(
                    labelText: type == VoucherType.expense
                        ? l10n.t('Category', 'श्रेणी')
                        : l10n.t('Narration', 'तपशील'),
                    hintText: type == VoucherType.expense
                        ? l10n.t(
                            'Freight, rent, electricity…',
                            'भाडे, वीज, वाहतूक…',
                          )
                        : null,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                TextFormField(
                  controller: _notes,
                  maxLines: 2,
                  decoration: InputDecoration(
                    labelText: l10n.t('Notes', 'टिप्पणी'),
                  ),
                ),
                if (type != VoucherType.expense) ...<Widget>[
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    l10n.t(
                      'Receipts and payments settle open invoices of the selected '
                          'party oldest first.',
                      'जमा आणि देयके निवडलेल्या पक्षकाराची जुनी बाकी बीजके आधी चुकवतात.',
                    ),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(false),
          child: Text(l10n.commonCancel),
        ),
        OutlinedButton(
          key: const Key('voucher-save-draft'),
          onPressed: _saving ? null : () => _save(submit: false),
          child: Text(l10n.t('Save draft', 'मसुदा जतन करा')),
        ),
        FilledButton.icon(
          key: const Key('voucher-submit'),
          onPressed: _saving ? null : () => _save(submit: true),
          icon: _saving
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.check_rounded, size: 18),
          label: Text(
            canApprove
                ? l10n.t('Post voucher', 'व्हाउचर नोंदवा')
                : l10n.t('Submit for approval', 'मंजुरीसाठी पाठवा'),
          ),
        ),
      ],
    );
  }
}
