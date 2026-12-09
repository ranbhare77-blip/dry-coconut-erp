import 'package:erp_core/erp_core.dart';
import 'package:erp_ui/erp_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/app_router.dart';
import '../../../core/providers/data_providers.dart';
import '../../../localization/app_localizations.dart';
import '../../../localization/formatters.dart';
import '../../../localization/labels.dart';
import '../../../widgets/common.dart';
import '../../../widgets/report_table.dart';

class AccountLedgerPage extends ConsumerStatefulWidget {
  const AccountLedgerPage({super.key, required this.accountId});

  final String accountId;

  @override
  ConsumerState<AccountLedgerPage> createState() => _AccountLedgerPageState();
}

class _AccountLedgerPageState extends ConsumerState<AccountLedgerPage> {
  late DateTime _from;
  late DateTime _to;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _from = financialYearStart(now);
    _to = now;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final accounts =
        ref.watch(accountsProvider(true)).valueOrNull ?? const <Account>[];
    Account? account;
    for (final entry in accounts) {
      if (entry.id == widget.accountId) {
        account = entry;
      }
    }
    final ledger = ref.watch(
      accountLedgerProvider((
        accountId: widget.accountId,
        from: _from,
        to: _to,
      )),
    );

    return SingleChildScrollView(
      key: const Key('account-ledger-page'),
      padding: context.pagePadding,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1200),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              PageHeader(
                eyebrow: l10n.t('General ledger', 'सामान्य खतावणी'),
                title: account?.name ?? l10n.t('Account ledger', 'खाते खतावणी'),
                subtitle: account == null
                    ? l10n.t(
                        'Account details are loading.',
                        'खाते तपशील लोड होत आहेत.',
                      )
                    : '${account.code} · ${l10n.accountTypeLabel(account.type)}',
                actions: <Widget>[
                  OutlinedButton.icon(
                    onPressed: () => context.go(AppRoutes.accounts),
                    icon: const Icon(Icons.arrow_back_rounded, size: 18),
                    label: Text(l10n.t('Chart of accounts', 'खाते यादी')),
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
                child: AsyncPanel<List<LedgerRow>>(
                  value: ledger,
                  onRetry: () => ref.invalidate(
                    accountLedgerProvider((
                      accountId: widget.accountId,
                      from: _from,
                      to: _to,
                    )),
                  ),
                  builder: (rows) {
                    final debitTotal = rows.fold<int>(
                      0,
                      (sum, row) => sum + row.debitPaise,
                    );
                    final creditTotal = rows.fold<int>(
                      0,
                      (sum, row) => sum + row.creditPaise,
                    );
                    final first = rows.isEmpty ? null : rows.first;
                    final opening = first == null
                        ? 0
                        : first.balancePaise -
                              first.debitPaise +
                              first.creditPaise;
                    final closing = rows.isEmpty
                        ? opening
                        : rows.last.balancePaise;
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        Padding(
                          padding: const EdgeInsets.all(AppSpacing.xl),
                          child: SectionHeader(
                            title: l10n.t('Ledger statement', 'खतावणी विवरण'),
                            subtitle: l10n.t(
                              '${formatDate(_from)} to ${formatDate(_to)} · '
                                  '${rows.length} postings',
                              '${formatDate(_from)} ते ${formatDate(_to)} · '
                                  '${rows.length} नोंदी',
                            ),
                            trailing: AppBadge(
                              label: l10n.t(
                                'Closing ${formatMoney(closing)}',
                                'अखेर ${formatMoney(closing)}',
                              ),
                              tone: closing >= 0
                                  ? AppBadgeTone.info
                                  : AppBadgeTone.warning,
                            ),
                          ),
                        ),
                        const Divider(height: 1),
                        Padding(
                          padding: const EdgeInsets.all(AppSpacing.lg),
                          child: ReportTable(
                            minWidth: 860,
                            emptyMessage: l10n.t(
                              'No postings in this period.',
                              'या कालावधीत नोंदी नाहीत.',
                            ),
                            columns: const <ReportColumn>[
                              ReportColumn('Date', flex: 1.2),
                              ReportColumn('Voucher', flex: 1.5),
                              ReportColumn('Narration', flex: 3.2),
                              ReportColumn('Debit', flex: 1.4, numeric: true),
                              ReportColumn('Credit', flex: 1.4, numeric: true),
                              ReportColumn('Balance', flex: 1.5, numeric: true),
                            ],
                            rows: <List<Widget>>[
                              for (final row in rows)
                                <Widget>[
                                  Text(formatDate(row.date)),
                                  Text(row.voucherNumber),
                                  Text(
                                    row.narration,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  Text(
                                    row.debitPaise == 0
                                        ? ''
                                        : formatMoney(row.debitPaise),
                                  ),
                                  Text(
                                    row.creditPaise == 0
                                        ? ''
                                        : formatMoney(row.creditPaise),
                                  ),
                                  Text(
                                    formatMoney(row.balancePaise),
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                            ],
                          ),
                        ),
                        const Divider(height: 1),
                        Padding(
                          padding: const EdgeInsets.all(AppSpacing.lg),
                          child: Row(
                            children: <Widget>[
                              Expanded(
                                child: Text(
                                  l10n.t(
                                    'Opening ${formatMoney(opening)} · '
                                        'Debits ${formatMoney(debitTotal)} · '
                                        'Credits ${formatMoney(creditTotal)}',
                                    'प्रारंभ ${formatMoney(opening)} · '
                                        'नावे ${formatMoney(debitTotal)} · '
                                        'जमा ${formatMoney(creditTotal)}',
                                  ),
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ),
                              Text(
                                l10n.t('Closing balance', 'अखेरची शिल्लक'),
                                style: theme.textTheme.bodySmall,
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              MoneyText(closing, size: 16),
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
