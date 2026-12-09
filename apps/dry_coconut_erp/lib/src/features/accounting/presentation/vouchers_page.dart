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
import 'voucher_editor_dialog.dart';

class VouchersPage extends ConsumerStatefulWidget {
  const VouchersPage({super.key, required this.type});

  final VoucherType type;

  @override
  ConsumerState<VouchersPage> createState() => _VouchersPageState();
}

class _VouchersPageState extends ConsumerState<VouchersPage> {
  final _search = TextEditingController();
  VoucherStatus? _status;
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  AppPermission get _permission => widget.type == VoucherType.expense
      ? AppPermission.manageExpenses
      : AppPermission.managePayments;

  void _refresh() {
    ref.invalidate(vouchersProvider);
    ref.invalidate(journalEntriesProvider);
    ref.invalidate(dashboardProvider);
    ref.invalidate(pendingApprovalProvider);
    ref.invalidate(partyBalancesProvider);
    ref.invalidate(outstandingProvider);
    refreshReports(ref);
  }

  Future<void> _create() async {
    final saved = await showVoucherEditor(context, type: widget.type);
    if (saved == true && mounted) {
      _refresh();
    }
  }

  Future<void> _open(Voucher voucher) async {
    final changed = await showDialog<bool>(
      context: context,
      builder: (context) => _VoucherDetailDialog(voucher: voucher),
    );
    if (changed == true && mounted) {
      _refresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final label = l10n.voucherTypeLabel(widget.type);
    final vouchers = ref.watch(
      vouchersProvider((type: widget.type, status: _status)),
    );
    final canCreate = ref.watch(canProvider(_permission));

    return AsyncPanel<List<Voucher>>(
      value: vouchers,
      onRetry: () => ref.invalidate(
        vouchersProvider((type: widget.type, status: _status)),
      ),
      builder: (rows) {
        final filtered = rows
            .where((voucher) {
              if (_query.isEmpty) {
                return true;
              }
              final needle = _query.toLowerCase();
              return voucher.displayNumber.toLowerCase().contains(needle) ||
                  voucher.partyName.toLowerCase().contains(needle) ||
                  voucher.reference.toLowerCase().contains(needle) ||
                  voucher.category.toLowerCase().contains(needle);
            })
            .toList(growable: false);
        final total = filtered
            .where((voucher) => voucher.status == VoucherStatus.approved)
            .fold<int>(0, (sum, voucher) => sum + voucher.amountPaise);

        return SingleChildScrollView(
          key: Key('vouchers-${widget.type.code}-page'),
          padding: context.pagePadding,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1280),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  PageHeader(
                    eyebrow: l10n.t('Accounting', 'हिशोब'),
                    title: label,
                    subtitle: widget.type == VoucherType.receipt
                        ? l10n.t(
                            'Money received from customers, allocated to open invoices.',
                            'ग्राहकांकडून मिळालेली रक्कम, बाकी बीजकांना वर्ग.',
                          )
                        : widget.type == VoucherType.payment
                        ? l10n.t(
                            'Money paid to suppliers, allocated to open bills.',
                            'पुरवठादारांना दिलेली रक्कम, बाकी बिलांना वर्ग.',
                          )
                        : l10n.t(
                            'Freight, rent, utilities and other operating expenses '
                                'with optional GST input credit.',
                            'वाहतूक, भाडे, वीज आणि इतर खर्च, ऐच्छिक जीएसटी आदान जमासह.',
                          ),
                    actions: <Widget>[
                      OutlinedButton.icon(
                        onPressed: () => _openLedger(context),
                        icon: const Icon(Icons.menu_book_outlined, size: 18),
                        label: Text(l10n.t('Chart of accounts', 'खाते यादी')),
                      ),
                      if (canCreate)
                        FilledButton.icon(
                          key: Key('add-${widget.type.code}'),
                          onPressed: _create,
                          icon: const Icon(Icons.add_rounded, size: 18),
                          label: Text(l10n.t('New $label', 'नवीन $label')),
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  AppCard(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        SearchField(
                          controller: _search,
                          hint: l10n.t(
                            'Search number, party or reference',
                            'क्रमांक, पक्षकार किंवा संदर्भ शोधा',
                          ),
                          onChanged: (value) =>
                              setState(() => _query = value.trim()),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Wrap(
                          spacing: AppSpacing.sm,
                          runSpacing: AppSpacing.sm,
                          children: <Widget>[
                            _FilterChip(
                              label: l10n.commonAll,
                              selected: _status == null,
                              onTap: () => setState(() => _status = null),
                            ),
                            for (final status in VoucherStatus.values)
                              _FilterChip(
                                label: l10n.voucherStatusLabel(status),
                                selected: _status == status,
                                onTap: () => setState(() => _status = status),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  AppCard(
                    padding: EdgeInsets.zero,
                    child: filtered.isEmpty
                        ? EmptyState(
                            icon: widget.type == VoucherType.receipt
                                ? Icons.call_received_rounded
                                : widget.type == VoucherType.payment
                                ? Icons.call_made_rounded
                                : Icons.receipt_outlined,
                            title: l10n.t(
                              'No $label vouchers',
                              '$label व्हाउचर नाहीत',
                            ),
                            message: l10n.t(
                              'Create the first $label voucher. Approved vouchers '
                                  'post to the ledger immediately.',
                              'पहिला $label व्हाउचर तयार करा. मंजूर व्हाउचर लगेच खतावणीत नोंदतात.',
                            ),
                            action: canCreate
                                ? FilledButton.icon(
                                    onPressed: _create,
                                    icon: const Icon(
                                      Icons.add_rounded,
                                      size: 18,
                                    ),
                                    label: Text(
                                      l10n.t('New $label', 'नवीन $label'),
                                    ),
                                  )
                                : null,
                          )
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: <Widget>[
                              Padding(
                                padding: const EdgeInsets.all(AppSpacing.lg),
                                child: Row(
                                  children: <Widget>[
                                    Expanded(
                                      child: Text(
                                        l10n.t(
                                          '${filtered.length} vouchers',
                                          '${filtered.length} व्हाउचर',
                                        ),
                                        style: theme.textTheme.bodySmall
                                            ?.copyWith(
                                              color: theme
                                                  .colorScheme
                                                  .onSurfaceVariant,
                                            ),
                                      ),
                                    ),
                                    Text(
                                      l10n.t('Approved total', 'मंजूर एकूण'),
                                      style: theme.textTheme.bodySmall
                                          ?.copyWith(
                                            color: theme
                                                .colorScheme
                                                .onSurfaceVariant,
                                          ),
                                    ),
                                    const SizedBox(width: AppSpacing.sm),
                                    MoneyText(total, size: 14),
                                  ],
                                ),
                              ),
                              const Divider(height: 1),
                              for (
                                var index = 0;
                                index < filtered.length;
                                index++
                              ) ...<Widget>[
                                _VoucherRow(
                                  voucher: filtered[index],
                                  onTap: () => _open(filtered[index]),
                                ),
                                if (index != filtered.length - 1)
                                  const Divider(height: 1),
                              ],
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

  void _openLedger(BuildContext context) {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (context) => const _AccountsSheet(),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return FilterChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      showCheckmark: false,
      selectedColor: theme.colorScheme.primaryContainer,
      labelStyle: theme.textTheme.bodySmall?.copyWith(
        fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
        color: selected
            ? theme.colorScheme.primary
            : theme.colorScheme.onSurfaceVariant,
      ),
    );
  }
}

class _VoucherRow extends StatelessWidget {
  const _VoucherRow({required this.voucher, required this.onTap});

  final Voucher voucher;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final party = voucher.type == VoucherType.expense
        ? voucher.expenseAccountName
        : voucher.partyName;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final identity = Row(
              children: <Widget>[
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(AppRadii.md),
                    border: Border.all(color: theme.colorScheme.outlineVariant),
                  ),
                  child: Icon(
                    voucher.type == VoucherType.receipt
                        ? Icons.call_received_rounded
                        : voucher.type == VoucherType.payment
                        ? Icons.call_made_rounded
                        : Icons.receipt_outlined,
                    size: 19,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Flexible(
                            child: Text(
                              voucher.displayNumber,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleSmall,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          AppBadge(
                            label: l10n.voucherStatusLabel(voucher.status),
                            tone: voucherTone(voucher.status),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        <String>[
                          if (party.isNotEmpty) party,
                          formatDate(voucher.date),
                          if (voucher.reference.isNotEmpty) voucher.reference,
                          if (voucher.category.isNotEmpty) voucher.category,
                        ].join(' · '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
            final amount = Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: <Widget>[
                MoneyText(voucher.amountPaise, size: 15),
                const SizedBox(height: 2),
                Text(
                  [
                    voucher.mode,
                    if (voucher.accountName.isNotEmpty) voucher.accountName,
                  ].join(' · '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            );
            if (constraints.maxWidth < 720) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  identity,
                  const SizedBox(height: AppSpacing.sm),
                  Align(alignment: Alignment.centerRight, child: amount),
                ],
              );
            }
            return Row(
              children: <Widget>[
                Expanded(child: identity),
                const SizedBox(width: AppSpacing.md),
                amount,
                const SizedBox(width: AppSpacing.sm),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 20,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _VoucherDetailDialog extends ConsumerStatefulWidget {
  const _VoucherDetailDialog({required this.voucher});

  final Voucher voucher;

  @override
  ConsumerState<_VoucherDetailDialog> createState() =>
      _VoucherDetailDialogState();
}

class _VoucherDetailDialogState extends ConsumerState<_VoucherDetailDialog> {
  bool _changed = false;

  Future<void> _run(Future<void> Function(AppUser actor) action) async {
    final actor = ref.read(currentUserProvider);
    final l10n = AppLocalizations.of(context);
    await runAction(
      context,
      () => action(actor),
      success: l10n.t('Voucher updated.', 'व्हाउचर अद्ययावत झाला.'),
    );
    if (mounted) {
      setState(() => _changed = true);
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final voucher = widget.voucher;
    final canApprove = ref.watch(canProvider(AppPermission.manageApprovals));
    final isExpense = voucher.type == VoucherType.expense;

    return AlertDialog(
      title: Row(
        children: <Widget>[
          Flexible(child: Text(voucher.displayNumber)),
          const SizedBox(width: AppSpacing.sm),
          AppBadge(
            label: l10n.voucherStatusLabel(voucher.status),
            tone: voucherTone(voucher.status),
          ),
        ],
      ),
      content: SizedBox(
        width: 620,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              LabeledValue(
                label: l10n.t('Type', 'प्रकार'),
                value: l10n.voucherTypeLabel(voucher.type),
                icon: Icons.swap_horiz_rounded,
              ),
              LabeledValue(
                label: l10n.t('Date', 'तारीख'),
                value: formatDate(voucher.date),
                icon: Icons.event_outlined,
              ),
              if (!isExpense)
                LabeledValue(
                  label: voucher.type == VoucherType.receipt
                      ? l10n.t('Customer', 'ग्राहक')
                      : l10n.t('Supplier', 'पुरवठादार'),
                  value: voucher.partyName,
                  icon: Icons.person_outline_rounded,
                ),
              if (isExpense)
                LabeledValue(
                  label: l10n.t('Expense account', 'खर्च खाते'),
                  value: voucher.expenseAccountName,
                  icon: Icons.receipt_outlined,
                ),
              LabeledValue(
                label: voucher.type == VoucherType.receipt
                    ? l10n.t('Received into', 'जमा खाते')
                    : l10n.t('Paid from', 'देय खाते'),
                value: voucher.accountName,
                icon: Icons.account_balance_outlined,
              ),
              LabeledValue(
                label: l10n.t('Mode', 'पद्धत'),
                value: l10n.paymentModeLabel(voucher.mode),
                icon: Icons.payments_outlined,
              ),
              if (voucher.reference.isNotEmpty)
                LabeledValue(
                  label: l10n.t('Reference', 'संदर्भ'),
                  value: voucher.reference,
                  icon: Icons.tag_rounded,
                ),
              if (voucher.category.isNotEmpty)
                LabeledValue(
                  label: isExpense
                      ? l10n.t('Category', 'श्रेणी')
                      : l10n.t('Narration', 'तपशील'),
                  value: voucher.category,
                  icon: Icons.notes_rounded,
                ),
              if (voucher.notes.isNotEmpty)
                LabeledValue(
                  label: l10n.t('Notes', 'टिप्पणी'),
                  value: voucher.notes,
                  icon: Icons.sticky_note_2_outlined,
                ),
              if (voucher.approvedByName != null)
                LabeledValue(
                  label: l10n.t('Approved by', 'मंजूर करणारे'),
                  value: voucher.approvedByName!,
                  icon: Icons.verified_user_outlined,
                ),
              if (voucher.cancellationReason != null)
                LabeledValue(
                  label: l10n.t('Cancellation reason', 'रद्द करण्याचे कारण'),
                  value: voucher.cancellationReason!,
                  icon: Icons.info_outline_rounded,
                ),
              const Divider(height: AppSpacing.xl),
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      l10n.t('Amount', 'रक्कम'),
                      style: theme.textTheme.titleSmall,
                    ),
                  ),
                  MoneyText(voucher.amountPaise, size: 20),
                ],
              ),
              if (isExpense && voucher.gstPaise > 0) ...<Widget>[
                const SizedBox(height: AppSpacing.xs),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        l10n.t('Included GST input', 'समाविष्ट जीएसटी आदान'),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                    MoneyText(voucher.gstPaise, size: 13),
                  ],
                ),
              ],
              if (voucher.allocations.isNotEmpty) ...<Widget>[
                const SizedBox(height: AppSpacing.lg),
                Text(
                  l10n.t('Allocated to invoices', 'बीजकांना वर्ग'),
                  style: theme.textTheme.titleSmall,
                ),
                const SizedBox(height: AppSpacing.sm),
                for (final allocation in voucher.allocations)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            '${allocation.documentNumber} · '
                            '${allocation.documentType}',
                            style: theme.textTheme.bodySmall,
                          ),
                        ),
                        MoneyText(allocation.amountPaise, size: 13),
                      ],
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
      actions: <Widget>[
        if (voucher.isEditable) ...<Widget>[
          OutlinedButton.icon(
            onPressed: () async {
              final saved = await showVoucherEditor(
                context,
                type: voucher.type,
                existing: voucher,
              );
              if (saved == true && context.mounted) {
                Navigator.of(context).pop(true);
              }
            },
            icon: const Icon(Icons.edit_outlined, size: 18),
            label: Text(l10n.t('Edit', 'संपादित करा')),
          ),
        ],
        if (voucher.status == VoucherStatus.pendingApproval &&
            canApprove) ...<Widget>[
          FilledButton.icon(
            key: const Key('voucher-approve'),
            onPressed: () => _run(
              (actor) => ref
                  .read(erpRepositoryProvider)
                  .approveVoucher(voucherId: voucher.id, actor: actor),
            ),
            icon: const Icon(Icons.verified_outlined, size: 18),
            label: Text(l10n.t('Approve & post', 'मंजूर आणि नोंदवा')),
          ),
        ],
        if (voucher.status == VoucherStatus.approved && canApprove) ...<Widget>[
          OutlinedButton.icon(
            key: const Key('voucher-cancel'),
            style: OutlinedButton.styleFrom(
              foregroundColor: theme.colorScheme.error,
            ),
            onPressed: () async {
              final reason = await promptTextDialog(
                context,
                title: l10n.t(
                  'Cancel this voucher?',
                  'हा व्हाउचर रद्द करायचा?',
                ),
                label: l10n.t('Cancellation reason', 'रद्द करण्याचे कारण'),
                confirmLabel: l10n.t('Cancel voucher', 'व्हाउचर रद्द करा'),
              );
              if (reason == null || !context.mounted) {
                return;
              }
              await _run(
                (actor) => ref
                    .read(erpRepositoryProvider)
                    .cancelVoucher(
                      voucherId: voucher.id,
                      actor: actor,
                      reason: reason,
                    ),
              );
            },
            icon: const Icon(Icons.block_rounded, size: 18),
            label: Text(l10n.t('Cancel', 'रद्द करा')),
          ),
        ],
        TextButton(
          onPressed: () => Navigator.of(context).pop(_changed),
          child: Text(l10n.commonClose),
        ),
      ],
    );
  }
}

/// Compact account list used from voucher pages before the full page route.
class _AccountsSheet extends ConsumerWidget {
  const _AccountsSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final accounts = ref.watch(accountsProvider(true));
    return Scaffold(
      appBar: AppBar(title: Text(l10n.t('Chart of accounts', 'खाते यादी'))),
      body: AsyncPanel<List<Account>>(
        value: accounts,
        onRetry: () => ref.invalidate(accountsProvider(true)),
        builder: (rows) {
          final grouped = <AccountType, List<Account>>{};
          for (final account in rows) {
            grouped.putIfAbsent(account.type, () => <Account>[]).add(account);
          }
          return ListView(
            padding: context.pagePadding,
            children: <Widget>[
              for (final type in AccountType.values)
                if (grouped[type] != null) ...<Widget>[
                  Padding(
                    padding: const EdgeInsets.only(
                      top: AppSpacing.lg,
                      bottom: AppSpacing.sm,
                    ),
                    child: Text(
                      l10n.accountTypeLabel(type).toUpperCase(),
                      style: AppTypography.style(
                        size: 10,
                        weight: FontWeight.w800,
                        color: theme.colorScheme.onSurfaceVariant,
                        letterSpacing: 1,
                      ),
                    ),
                  ),
                  for (final account in grouped[type]!)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(
                        account.isTreasury
                            ? Icons.account_balance_wallet_outlined
                            : Icons.menu_book_outlined,
                        size: 20,
                      ),
                      title: Text(account.name),
                      subtitle: Text(
                        '${account.code} · ${l10n.accountTypeLabel(type)}',
                      ),
                      trailing: Wrap(
                        spacing: AppSpacing.xs,
                        children: <Widget>[
                          if (account.isTreasury)
                            AppBadge(
                              label: l10n.t('Treasury', 'तिजोरी'),
                              tone: AppBadgeTone.info,
                            ),
                          if (!account.isActive)
                            AppBadge(
                              label: l10n.t('Inactive', 'निष्क्रिय'),
                              tone: AppBadgeTone.neutral,
                            ),
                        ],
                      ),
                    ),
                ],
            ],
          );
        },
      ),
    );
  }
}
