import 'package:erp_core/erp_core.dart';
import 'package:erp_ui/erp_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/data_providers.dart';
import '../../../localization/app_localizations.dart';
import '../../../localization/formatters.dart';
import '../../../widgets/common.dart';
import '../../../widgets/report_table.dart';

class GstReportPage extends ConsumerStatefulWidget {
  const GstReportPage({super.key});

  @override
  ConsumerState<GstReportPage> createState() => _GstReportPageState();
}

class _GstReportPageState extends ConsumerState<GstReportPage> {
  late DateTime _from;
  late DateTime _to;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _from = DateTime(now.year, now.month);
    _to = now;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final report = ref.watch(gstReportProvider((from: _from, to: _to)));

    return SingleChildScrollView(
      key: const Key('gst-page'),
      padding: context.pagePadding,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1240),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              PageHeader(
                eyebrow: l10n.t('Tax', 'कर'),
                title: l10n.t('GST summary', 'जीएसटी सारांश'),
                subtitle: l10n.t(
                  'Outward and inward supplies from approved documents. '
                      'Figures are value-exact and reconcile with the ledger.',
                  'मंजूर कागदपत्रांतील जावक आणि आवक पुरवठा. आकडे मूल्य-अचूक असून '
                      'खतावणीशी जुळतात.',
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
              AsyncPanel<GstReport>(
                value: report,
                onRetry: () =>
                    ref.invalidate(gstReportProvider((from: _from, to: _to))),
                builder: (data) {
                  final payable = data.netPayablePaise;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      ResponsiveGrid(
                        compactColumns: 1,
                        mediumColumns: 3,
                        expandedColumns: 3,
                        children: <Widget>[
                          _GstTile(
                            label: l10n.t('Output tax', 'जावक कर'),
                            value: formatMoney(data.outputTaxPaise),
                            caption: l10n.t(
                              'Sales and sale returns',
                              'विक्री आणि विक्री परत',
                            ),
                            tone: AppBadgeTone.warning,
                          ),
                          _GstTile(
                            label: l10n.t('Input tax credit', 'आदान कर जमा'),
                            value: formatMoney(data.inputTaxPaise),
                            caption: l10n.t(
                              'Purchases, returns and expenses',
                              'खरेदी, परत आणि खर्च',
                            ),
                            tone: AppBadgeTone.success,
                          ),
                          _GstTile(
                            label: payable >= 0
                                ? l10n.t('Net payable', 'निव्वळ देय')
                                : l10n.t('Net refundable', 'निव्वळ परतावा'),
                            value: formatMoney(payable.abs()),
                            caption: l10n.t(
                              'Output tax − input tax',
                              'जावक कर − आदान कर',
                            ),
                            tone: payable >= 0
                                ? AppBadgeTone.danger
                                : AppBadgeTone.info,
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      _Section(
                        title: l10n.t('Outward supplies', 'जावक पुरवठा'),
                        subtitle: l10n.t(
                          'GSTR-1 style summary of approved sales and sale returns.',
                          'मंजूर विक्री आणि विक्री परत यांचा जीएसटीआर-१ धर्तीचा सारांश.',
                        ),
                        rows: data.outward,
                        totalTaxPaise: data.outputTaxPaise,
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      _Section(
                        title: l10n.t('Inward supplies', 'आवक पुरवठा'),
                        subtitle: l10n.t(
                          'Purchases, purchase returns and GST-bearing expenses.',
                          'खरेदी, खरेदी परत आणि जीएसटी असलेले खर्च.',
                        ),
                        rows: data.inward,
                        totalTaxPaise: data.inputTaxPaise,
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      AppCard(
                        color: theme.colorScheme.surfaceContainerLow,
                        child: Row(
                          children: <Widget>[
                            Icon(
                              Icons.info_outline_rounded,
                              size: 18,
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: Text(
                                l10n.t(
                                  'This summary is prepared from posted documents. '
                                      'File returns with your tax consultant after '
                                      'reconciling opening credits and cash payments.',
                                  'हा सारांश नोंदवलेल्या कागदपत्रांवरून तयार होतो. '
                                      'प्रारंभिक जमा आणि रोख देयके जुळवून घेतल्यानंतर '
                                      'तुमच्या कर सल्लागारासह परतावा दाखल करा.',
                                ),
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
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

class _GstTile extends StatelessWidget {
  const _GstTile({
    required this.label,
    required this.value,
    required this.caption,
    required this.tone,
  });

  final String label;
  final String value;
  final String caption;
  final AppBadgeTone tone;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  label,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              AppBadge(label: label, tone: tone),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            value,
            style: AppTypography.style(
              size: 26,
              weight: FontWeight.w800,
              color: theme.colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            caption,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({
    required this.title,
    required this.subtitle,
    required this.rows,
    required this.totalTaxPaise,
  });

  final String title;
  final String subtitle;
  final List<GstSummaryRow> rows;
  final int totalTaxPaise;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: SectionHeader(
              title: title,
              subtitle: subtitle,
              trailing: AppBadge(
                label: l10n.t(
                  'Tax ${formatMoney(totalTaxPaise)}',
                  'कर ${formatMoney(totalTaxPaise)}',
                ),
                tone: AppBadgeTone.info,
              ),
            ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: ReportTable(
              minWidth: 820,
              emptyMessage: l10n.t(
                'No supplies in this period.',
                'या कालावधीत पुरवठा नाही.',
              ),
              columns: const <ReportColumn>[
                ReportColumn('Section', flex: 1.2),
                ReportColumn('Description', flex: 2.4),
                ReportColumn('Taxable', flex: 1.5, numeric: true),
                ReportColumn('CGST', flex: 1.2, numeric: true),
                ReportColumn('SGST', flex: 1.2, numeric: true),
                ReportColumn('IGST', flex: 1.2, numeric: true),
                ReportColumn('Tax', flex: 1.4, numeric: true),
              ],
              rows: <List<Widget>>[
                for (final row in rows)
                  <Widget>[
                    Text(row.section),
                    Text(row.description),
                    Text(formatMoney(row.taxablePaise)),
                    Text(formatMoney(row.cgstPaise)),
                    Text(formatMoney(row.sgstPaise)),
                    Text(formatMoney(row.igstPaise)),
                    Text(
                      formatMoney(
                        row.cgstPaise + row.sgstPaise + row.igstPaise,
                      ),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
