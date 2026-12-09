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

class OutstandingPage extends ConsumerStatefulWidget {
  const OutstandingPage({super.key});

  @override
  ConsumerState<OutstandingPage> createState() => _OutstandingPageState();
}

class _OutstandingPageState extends ConsumerState<OutstandingPage> {
  PartyKind _kind = PartyKind.customer;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final outstanding = ref.watch(outstandingProvider(_kind));

    return SingleChildScrollView(
      key: const Key('outstanding-page'),
      padding: context.pagePadding,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1160),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              PageHeader(
                eyebrow: l10n.t('Receivables & payables', 'येणे आणि देणे'),
                title: l10n.t('Outstanding invoices', 'बाकी बीजके'),
                subtitle: l10n.t(
                  'Approved invoices with an unpaid balance. Receipts and '
                      'payments settle the oldest invoices first.',
                  'न भरलेली शिल्लक असलेली मंजूर बीजके. जमा आणि देयके सर्वात जुनी '
                      'बीजके आधी चुकवतात.',
                ),
                actions: <Widget>[
                  SegmentedButton<PartyKind>(
                    segments: <ButtonSegment<PartyKind>>[
                      ButtonSegment<PartyKind>(
                        value: PartyKind.customer,
                        label: Text(l10n.t('Customers', 'ग्राहक')),
                        icon: const Icon(Icons.call_received_rounded, size: 16),
                      ),
                      ButtonSegment<PartyKind>(
                        value: PartyKind.supplier,
                        label: Text(l10n.t('Suppliers', 'पुरवठादार')),
                        icon: const Icon(Icons.call_made_rounded, size: 16),
                      ),
                    ],
                    selected: <PartyKind>{_kind},
                    onSelectionChanged: (value) =>
                        setState(() => _kind = value.first),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xl),
              AsyncPanel<List<OutstandingDocument>>(
                value: outstanding,
                onRetry: () => ref.invalidate(outstandingProvider(_kind)),
                builder: (rows) {
                  final total = rows.fold<int>(
                    0,
                    (sum, row) => sum + row.outstandingPaise,
                  );
                  return AppCard(
                    padding: EdgeInsets.zero,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        Padding(
                          padding: const EdgeInsets.all(AppSpacing.xl),
                          child: SectionHeader(
                            title: _kind == PartyKind.customer
                                ? l10n.t('Customer receivables', 'ग्राहक येणे')
                                : l10n.t('Supplier payables', 'पुरवठादार देणे'),
                            subtitle: l10n.t(
                              '${rows.length} open invoices',
                              '${rows.length} बाकी बीजके',
                            ),
                            trailing: MoneyText(total, size: 18),
                          ),
                        ),
                        const Divider(height: 1),
                        Padding(
                          padding: const EdgeInsets.all(AppSpacing.lg),
                          child: ReportTable(
                            minWidth: 840,
                            emptyMessage: l10n.t(
                              'Nothing outstanding. Every approved invoice is settled.',
                              'काही बाकी नाही. प्रत्येक मंजूर बीजक चुकते आहे.',
                            ),
                            columns: const <ReportColumn>[
                              ReportColumn('Invoice', flex: 2),
                              ReportColumn('Date', flex: 1.2),
                              ReportColumn('Party', flex: 2.4),
                              ReportColumn('Total', flex: 1.4, numeric: true),
                              ReportColumn('Settled', flex: 1.4, numeric: true),
                              ReportColumn(
                                'Outstanding',
                                flex: 1.5,
                                numeric: true,
                              ),
                            ],
                            rows: <List<Widget>>[
                              for (final row in rows)
                                <Widget>[
                                  InkWell(
                                    onTap: () => context.go(
                                      AppRoutes.documentDetail(row.documentId),
                                    ),
                                    child: Text(
                                      row.number,
                                      style: theme.textTheme.bodySmall
                                          ?.copyWith(
                                            fontWeight: FontWeight.w700,
                                            color: theme.colorScheme.primary,
                                          ),
                                    ),
                                  ),
                                  Text(formatDate(row.date)),
                                  Text(row.partyName),
                                  Text(formatMoney(row.totalPaise)),
                                  Text(formatMoney(row.allocatedPaise)),
                                  Text(
                                    formatMoney(row.outstandingPaise),
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.warning,
                                    ),
                                  ),
                                ],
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
