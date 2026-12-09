import 'package:erp_core/erp_core.dart';
import 'package:erp_ui/erp_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/data_providers.dart';
import '../../../localization/app_localizations.dart';
import '../../../localization/formatters.dart';
import '../../../localization/labels.dart';
import '../../../widgets/common.dart';
import '../../../widgets/report_table.dart';

class TrialBalancePage extends ConsumerStatefulWidget {
  const TrialBalancePage({super.key});

  @override
  ConsumerState<TrialBalancePage> createState() => _TrialBalancePageState();
}

class _TrialBalancePageState extends ConsumerState<TrialBalancePage> {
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
    final report = ref.watch(trialBalanceProvider((from: _from, to: _to)));

    return SingleChildScrollView(
      key: const Key('trial-balance-page'),
      padding: context.pagePadding,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1200),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              PageHeader(
                eyebrow: l10n.t('Financial reports', 'आर्थिक अहवाल'),
                title: l10n.t('Trial balance', 'ताळेबंद चाचणी'),
                subtitle: l10n.t(
                  'Debit and credit totals for every account in the selected '
                      'period. A healthy ledger balances exactly.',
                  'निवडलेल्या कालावधीतील प्रत्येक खात्याची नावे आणि जमा बेरीज. '
                      'निरोगी खतावणी अचूक संतुलित असते.',
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              DateRangeSelector(
                from: _from,
                to: _to,
                onFromChanged: (value) => setState(() => _from = value),
                onToChanged: (value) => setState(() => _to = value),
              ),
              const SizedBox(height: AppSpacing.lg),
              AsyncPanel<TrialBalanceReport>(
                value: report,
                onRetry: () => ref.invalidate(
                  trialBalanceProvider((from: _from, to: _to)),
                ),
                builder: (data) {
                  return AppCard(
                    padding: EdgeInsets.zero,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        Padding(
                          padding: const EdgeInsets.all(AppSpacing.xl),
                          child: SectionHeader(
                            title: l10n.t('Account balances', 'खाते शिल्लक'),
                            subtitle: l10n.t(
                              '${data.rows.length} accounts · '
                                  '${formatDate(data.from)} to '
                                  '${formatDate(data.to)}',
                              '${data.rows.length} खाती · '
                                  '${formatDate(data.from)} ते ${formatDate(data.to)}',
                            ),
                            trailing: AppBadge(
                              label: data.isBalanced
                                  ? l10n.t('Balanced', 'संतुलित')
                                  : l10n.t('Out of balance', 'असंतुलित'),
                              tone: data.isBalanced
                                  ? AppBadgeTone.success
                                  : AppBadgeTone.danger,
                              icon: data.isBalanced
                                  ? Icons.check_rounded
                                  : Icons.warning_amber_rounded,
                            ),
                          ),
                        ),
                        const Divider(height: 1),
                        Padding(
                          padding: const EdgeInsets.all(AppSpacing.lg),
                          child: ReportTable(
                            minWidth: 760,
                            emptyMessage: l10n.t(
                              'No posted balances in this period.',
                              'या कालावधीत नोंदवलेली शिल्लक नाही.',
                            ),
                            columns: const <ReportColumn>[
                              ReportColumn('Code', flex: 1),
                              ReportColumn('Account', flex: 3),
                              ReportColumn('Type', flex: 1.4),
                              ReportColumn('Debit', flex: 1.5, numeric: true),
                              ReportColumn('Credit', flex: 1.5, numeric: true),
                            ],
                            rows: <List<Widget>>[
                              for (final row in data.rows)
                                <Widget>[
                                  Text(row.code),
                                  Text(
                                    row.name,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  Text(l10n.accountTypeLabel(row.type)),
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
                                  l10n.t('Total', 'एकूण'),
                                  style: theme.textTheme.titleSmall,
                                ),
                              ),
                              SizedBox(
                                width: 150,
                                child: Text(
                                  formatMoney(data.debitPaise),
                                  textAlign: TextAlign.right,
                                  style: theme.textTheme.titleSmall,
                                ),
                              ),
                              const SizedBox(width: AppSpacing.xl),
                              SizedBox(
                                width: 150,
                                child: Text(
                                  formatMoney(data.creditPaise),
                                  textAlign: TextAlign.right,
                                  style: theme.textTheme.titleSmall,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
