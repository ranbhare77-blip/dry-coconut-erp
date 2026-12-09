import 'package:erp_core/erp_core.dart';
import 'package:erp_ui/erp_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/data_providers.dart';
import '../../../core/repository/repository_provider.dart';
import '../../../localization/app_localizations.dart';
import '../../../localization/formatters.dart';
import '../../../widgets/common.dart';
import '../../../widgets/report_table.dart';
import '../../auth/application/session_controller.dart';

class JournalsPage extends ConsumerStatefulWidget {
  const JournalsPage({super.key});

  @override
  ConsumerState<JournalsPage> createState() => _JournalsPageState();
}

class _JournalsPageState extends ConsumerState<JournalsPage> {
  late DateTime _from;
  late DateTime _to;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _from = financialYearStart(now);
    _to = now;
  }

  void _refresh() {
    ref.invalidate(journalEntriesProvider);
    ref.invalidate(accountLedgerProvider);
    ref.invalidate(partyLedgerProvider);
    refreshReports(ref);
  }

  Future<void> _post() async {
    final posted = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => const _ManualJournalDialog(),
    );
    if (posted == true && mounted) {
      _refresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final journals = ref.watch(journalEntriesProvider((from: _from, to: _to)));
    final canPost = ref.watch(canProvider(AppPermission.manageAccounting));

    return SingleChildScrollView(
      key: const Key('journals-page'),
      padding: context.pagePadding,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1240),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              PageHeader(
                eyebrow: l10n.t('Double-entry ledger', 'दुहेरी-नोंद खतावणी'),
                title: l10n.t('Journal entries', 'जर्नल नोंदी'),
                subtitle: l10n.t(
                  'Every purchase, sale, receipt, payment and adjustment posts '
                      'here. Manual journals must balance before they can post.',
                  'प्रत्येक खरेदी, विक्री, जमा, देयक आणि दुरुस्ती येथे नोंदते. '
                      'मॅन्युअल जर्नल संतुलित असेल तरच नोंदते.',
                ),
                actions: <Widget>[
                  if (canPost)
                    FilledButton.icon(
                      key: const Key('journal-new'),
                      onPressed: _post,
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: Text(l10n.t('Manual journal', 'मॅन्युअल जर्नल')),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.xl),
              DateRangeSelector(
                from: _from,
                to: _to,
                onFromChanged: (value) => setState(() => _from = value),
                onToChanged: (value) => setState(() => _to = value),
              ),
              const SizedBox(height: AppSpacing.lg),
              AppCard(
                padding: EdgeInsets.zero,
                child: AsyncPanel<List<JournalEntry>>(
                  value: journals,
                  onRetry: () => ref.invalidate(
                    journalEntriesProvider((from: _from, to: _to)),
                  ),
                  builder: (rows) {
                    if (rows.isEmpty) {
                      return EmptyState(
                        icon: Icons.menu_book_outlined,
                        title: l10n.t(
                          'No journal entries',
                          'जर्नल नोंदी नाहीत',
                        ),
                        message: l10n.t(
                          'Approved documents and vouchers post automatically. '
                              'Manual journals appear here too.',
                          'मंजूर कागदपत्रे आणि व्हाउचर स्वयंचलितपणे नोंदतात. '
                              'मॅन्युअल जर्नलही येथे दिसतात.',
                        ),
                      );
                    }
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        Padding(
                          padding: const EdgeInsets.all(AppSpacing.lg),
                          child: Row(
                            children: <Widget>[
                              Expanded(
                                child: Text(
                                  l10n.t(
                                    '${rows.length} entries · ${formatDate(_from)} – ${formatDate(_to)}',
                                    '${rows.length} नोंदी · ${formatDate(_from)} – ${formatDate(_to)}',
                                  ),
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ),
                              AppBadge(
                                label: l10n.t('Balanced', 'संतुलित'),
                                tone: AppBadgeTone.success,
                                icon: Icons.check_rounded,
                              ),
                            ],
                          ),
                        ),
                        const Divider(height: 1),
                        for (final journal in rows)
                          _JournalTile(journal: journal),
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

class _JournalTile extends StatelessWidget {
  const _JournalTile({required this.journal});

  final JournalEntry journal;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return ExpansionTile(
      shape: const Border(),
      collapsedShape: const Border(),
      tilePadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.xs,
      ),
      childrenPadding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        0,
        AppSpacing.lg,
        AppSpacing.lg,
      ),
      title: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(journal.voucherNumber, style: theme.textTheme.titleSmall),
                const SizedBox(height: 2),
                Text(
                  '${journal.narration} · ${formatDate(journal.date)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          MoneyText(journal.total.paise, size: 14),
        ],
      ),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Wrap(
          spacing: AppSpacing.xs,
          runSpacing: AppSpacing.xs,
          children: <Widget>[
            AppBadge(
              label: journal.sourceType == 'manual'
                  ? l10n.t('Manual', 'मॅन्युअल')
                  : journal.sourceType.replaceAll('_', ' '),
              tone: journal.sourceType == 'manual'
                  ? AppBadgeTone.info
                  : AppBadgeTone.neutral,
            ),
            Text(
              l10n.t(
                '${journal.lines.length} lines · by ${journal.createdByName}',
                '${journal.lines.length} ओळी · ${journal.createdByName}',
              ),
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
      children: <Widget>[
        ReportTable(
          minWidth: 620,
          columns: const <ReportColumn>[
            ReportColumn('Account', flex: 3),
            ReportColumn('Debit', flex: 1.4, numeric: true),
            ReportColumn('Credit', flex: 1.4, numeric: true),
          ],
          rows: <List<Widget>>[
            for (final line in journal.lines)
              <Widget>[
                Text('${line.accountCode} · ${line.accountName}'),
                Text(line.debitPaise == 0 ? '' : formatMoney(line.debitPaise)),
                Text(
                  line.creditPaise == 0 ? '' : formatMoney(line.creditPaise),
                ),
              ],
          ],
        ),
      ],
    );
  }
}

final class _JournalLineDraft {
  _JournalLineDraft({this.accountId});

  String? accountId;
  final TextEditingController debit = TextEditingController();
  final TextEditingController credit = TextEditingController();

  void dispose() {
    debit.dispose();
    credit.dispose();
  }
}

class _ManualJournalDialog extends ConsumerStatefulWidget {
  const _ManualJournalDialog();

  @override
  ConsumerState<_ManualJournalDialog> createState() =>
      _ManualJournalDialogState();
}

class _ManualJournalDialogState extends ConsumerState<_ManualJournalDialog> {
  final _formKey = GlobalKey<FormState>();
  final _narration = TextEditingController();
  final List<_JournalLineDraft> _lines = <_JournalLineDraft>[
    _JournalLineDraft(),
    _JournalLineDraft(),
  ];
  DateTime _date = DateTime.now();
  bool _saving = false;

  @override
  void dispose() {
    _narration.dispose();
    for (final line in _lines) {
      line.dispose();
    }
    super.dispose();
  }

  int get _debitTotal => _lines.fold<int>(0, (sum, line) {
    final value = tryParseMoneyPaise(line.debit.text);
    return sum + (value ?? 0);
  });

  int get _creditTotal => _lines.fold<int>(0, (sum, line) {
    final value = tryParseMoneyPaise(line.credit.text);
    return sum + (value ?? 0);
  });

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    final l10n = AppLocalizations.of(context);
    if (_debitTotal == 0 || _debitTotal != _creditTotal) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            l10n.t(
              'Total debits must equal total credits.',
              'एकूण नावे एकूण जमेशी समान असावीत.',
            ),
          ),
        ),
      );
      return;
    }
    final actor = ref.read(currentUserProvider);
    final inputs = <JournalLineInput>[];
    for (final line in _lines) {
      final debit = tryParseMoneyPaise(line.debit.text) ?? 0;
      final credit = tryParseMoneyPaise(line.credit.text) ?? 0;
      if (line.accountId == null || (debit == 0 && credit == 0)) {
        continue;
      }
      inputs.add(
        JournalLineInput(
          accountId: line.accountId!,
          debitPaise: debit,
          creditPaise: credit,
        ),
      );
    }
    setState(() => _saving = true);
    try {
      await ref
          .read(erpRepositoryProvider)
          .postJournal(
            date: _date,
            narration: _narration.text.trim(),
            lines: inputs,
            actor: actor,
          );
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
    final accounts =
        ref.watch(accountsProvider(false)).valueOrNull ?? const <Account>[];
    final balanced = _debitTotal > 0 && _debitTotal == _creditTotal;

    return AlertDialog(
      title: Text(l10n.t('Manual journal', 'मॅन्युअल जर्नल')),
      content: SizedBox(
        width: 780,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                LayoutBuilder(
                  builder: (context, constraints) {
                    if (constraints.maxWidth >= 520) {
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: <Widget>[
                          SizedBox(
                            width: 190,
                            child: DateField(
                              label: l10n.t('Date', 'तारीख'),
                              value: _date,
                              onChanged: (value) =>
                                  setState(() => _date = value),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: TextFormField(
                              controller: _narration,
                              decoration: InputDecoration(
                                labelText: l10n.t('Narration *', 'तपशील *'),
                              ),
                              validator: (value) =>
                                  value == null || value.trim().isEmpty
                                  ? l10n.t(
                                      'Enter a narration.',
                                      'तपशील प्रविष्ट करा.',
                                    )
                                  : null,
                            ),
                          ),
                        ],
                      );
                    }
                    return Column(
                      children: <Widget>[
                        DateField(
                          label: l10n.t('Date', 'तारीख'),
                          value: _date,
                          onChanged: (value) => setState(() => _date = value),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        TextFormField(
                          controller: _narration,
                          decoration: InputDecoration(
                            labelText: l10n.t('Narration *', 'तपशील *'),
                          ),
                          validator: (value) =>
                              value == null || value.trim().isEmpty
                              ? l10n.t(
                                  'Enter a narration.',
                                  'तपशील प्रविष्ट करा.',
                                )
                              : null,
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: AppSpacing.lg),
                for (var index = 0; index < _lines.length; index++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.md),
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final account = DropdownButtonFormField<String>(
                          key: ValueKey<String>('journal-account-$index'),
                          initialValue: _lines[index].accountId,
                          isExpanded: true,
                          decoration: InputDecoration(
                            labelText: l10n.t('Account *', 'खाते *'),
                          ),
                          items: <DropdownMenuItem<String>>[
                            for (final entry in accounts)
                              DropdownMenuItem<String>(
                                value: entry.id,
                                child: Text(
                                  '${entry.code} · ${entry.name}',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                          ],
                          onChanged: (value) =>
                              setState(() => _lines[index].accountId = value),
                        );
                        final debit = TextFormField(
                          controller: _lines[index].debit,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: InputDecoration(
                            labelText: l10n.t('Debit', 'नावे'),
                          ),
                          onChanged: (_) => setState(() {}),
                          validator: (value) =>
                              tryParseMoneyPaise(value ?? '') == null
                              ? l10n.t('Invalid', 'अवैध')
                              : null,
                        );
                        final credit = TextFormField(
                          controller: _lines[index].credit,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: InputDecoration(
                            labelText: l10n.t('Credit', 'जमा'),
                          ),
                          onChanged: (_) => setState(() {}),
                          validator: (value) =>
                              tryParseMoneyPaise(value ?? '') == null
                              ? l10n.t('Invalid', 'अवैध')
                              : null,
                        );
                        if (constraints.maxWidth < 620) {
                          return Column(
                            children: <Widget>[
                              account,
                              const SizedBox(height: AppSpacing.sm),
                              Row(
                                children: <Widget>[
                                  Expanded(child: debit),
                                  const SizedBox(width: AppSpacing.sm),
                                  Expanded(child: credit),
                                  const SizedBox(width: AppSpacing.xs),
                                  IconButton(
                                    tooltip: l10n.t('Remove line', 'ओळ काढा'),
                                    onPressed: _lines.length <= 2
                                        ? null
                                        : () => setState(() {
                                            _lines.removeAt(index).dispose();
                                          }),
                                    icon: const Icon(
                                      Icons.remove_circle_outline_rounded,
                                      size: 20,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          );
                        }
                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Expanded(flex: 4, child: account),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(flex: 2, child: debit),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(flex: 2, child: credit),
                            IconButton(
                              tooltip: l10n.t('Remove line', 'ओळ काढा'),
                              onPressed: _lines.length <= 2
                                  ? null
                                  : () => setState(() {
                                      _lines.removeAt(index).dispose();
                                    }),
                              icon: const Icon(
                                Icons.remove_circle_outline_rounded,
                                size: 20,
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: OutlinedButton.icon(
                    onPressed: () =>
                        setState(() => _lines.add(_JournalLineDraft())),
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: Text(l10n.t('Add line', 'ओळ जोडा')),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Container(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: balanced
                        ? AppColors.success.withValues(alpha: 0.08)
                        : theme.colorScheme.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(AppRadii.md),
                    border: Border.all(
                      color: balanced
                          ? AppColors.success.withValues(alpha: 0.4)
                          : theme.colorScheme.outlineVariant,
                    ),
                  ),
                  child: Row(
                    children: <Widget>[
                      Icon(
                        balanced
                            ? Icons.check_circle_rounded
                            : Icons.info_outline_rounded,
                        size: 18,
                        color: balanced
                            ? AppColors.success
                            : theme.colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          l10n.t(
                            'Debits ${formatMoney(_debitTotal)} · Credits ${formatMoney(_creditTotal)}',
                            'नावे ${formatMoney(_debitTotal)} · जमा ${formatMoney(_creditTotal)}',
                          ),
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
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
        FilledButton.icon(
          key: const Key('journal-post'),
          onPressed: _saving || !balanced ? null : _save,
          icon: _saving
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.post_add_rounded, size: 18),
          label: Text(l10n.t('Post journal', 'जर्नल नोंदवा')),
        ),
      ],
    );
  }
}
