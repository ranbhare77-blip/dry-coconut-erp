import 'package:erp_core/erp_core.dart';
import 'package:erp_ui/erp_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/data_providers.dart';
import '../../../localization/app_localizations.dart';
import '../../../localization/formatters.dart';
import '../../../widgets/common.dart';
import '../../../widgets/report_table.dart';

class TradingAccountPage extends ConsumerStatefulWidget {
  const TradingAccountPage({super.key});

  @override
  ConsumerState<TradingAccountPage> createState() => _TradingAccountPageState();
}

class _TradingAccountPageState extends ConsumerState<TradingAccountPage> {
  int? _startYear;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final current = FinancialYear.forDate(DateTime.now());
    final years = ref.watch(financialYearsProvider);
    final selected = _startYear ?? current.startYear;
    final report = ref.watch(tradingAccountProvider(selected));

    return SingleChildScrollView(
      key: const Key('trading-account-page'),
      padding: context.pagePadding,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 980),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              PageHeader(
                eyebrow: l10n.t('Financial reports', 'आर्थिक अहवाल'),
                title: l10n.t('Trading account', 'व्यापार खाते'),
                subtitle: l10n.t(
                  'Sales, purchases and gross profit for the financial year. '
                      'Closing stock is valued at weighted average cost.',
                  'आर्थिक वर्षातील विक्री, खरेदी आणि निव्वळ नफा. अखेरचा साठा '
                      'भारित सरासरी किमतीने मूल्यांकित केला जातो.',
                ),
                actions: <Widget>[
                  SizedBox(
                    width: 220,
                    child: years.when(
                      data: (records) => DropdownButtonFormField<int>(
                        initialValue:
                            records.any(
                              (record) => record.year.startYear == selected,
                            )
                            ? selected
                            : records.first.year.startYear,
                        decoration: InputDecoration(
                          labelText: l10n.t('Financial year', 'आर्थिक वर्ष'),
                        ),
                        items: <DropdownMenuItem<int>>[
                          for (final record in records)
                            DropdownMenuItem<int>(
                              value: record.year.startYear,
                              child: Text(record.year.label),
                            ),
                        ],
                        onChanged: (value) =>
                            setState(() => _startYear = value),
                      ),
                      loading: () => const SizedBox(
                        height: 48,
                        child: Center(child: CircularProgressIndicator()),
                      ),
                      error: (error, stackTrace) => Text('$error'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xl),
              AsyncPanel<TradingAccountReport>(
                value: report,
                onRetry: () => ref.invalidate(tradingAccountProvider(selected)),
                builder: (data) {
                  final profit = data.grossProfitPaise;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      AppCard(
                        padding: EdgeInsets.zero,
                        child: Column(
                          children: <Widget>[
                            _ReportLine(
                              label: l10n.t('Sales', 'विक्री'),
                              value: data.salesPaise,
                              strong: false,
                            ),
                            _ReportLine(
                              label: l10n.t(
                                'Less: sale returns',
                                'वजा: विक्री परत',
                              ),
                              value: -data.salesReturnsPaise,
                            ),
                            _ReportLine(
                              label: l10n.t('Net sales', 'निव्वळ विक्री'),
                              value: data.netSalesPaise,
                              strong: true,
                              bordered: true,
                            ),
                            _ReportLine(
                              label: l10n.t('Opening stock', 'प्रारंभिक साठा'),
                              value: data.openingStockPaise,
                            ),
                            _ReportLine(
                              label: l10n.t('Purchases', 'खरेदी'),
                              value: data.purchasesPaise,
                            ),
                            _ReportLine(
                              label: l10n.t(
                                'Less: purchase returns',
                                'वजा: खरेदी परत',
                              ),
                              value: -data.purchaseReturnsPaise,
                            ),
                            _ReportLine(
                              label: l10n.t(
                                'Less: closing stock',
                                'वजा: अखेरचा साठा',
                              ),
                              value: -data.closingStockPaise,
                            ),
                            _ReportLine(
                              label: l10n.t(
                                'Cost of goods sold',
                                'विकलेल्या मालाची किंमत',
                              ),
                              value: data.cogsPaise,
                              strong: true,
                              bordered: true,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      AppCard(
                        color: profit >= 0
                            ? AppColors.success.withValues(alpha: 0.08)
                            : AppColors.danger.withValues(alpha: 0.08),
                        borderColor: profit >= 0
                            ? AppColors.success.withValues(alpha: 0.4)
                            : AppColors.danger.withValues(alpha: 0.4),
                        child: Row(
                          children: <Widget>[
                            Icon(
                              profit >= 0
                                  ? Icons.trending_up_rounded
                                  : Icons.trending_down_rounded,
                              size: 26,
                              color: profit >= 0
                                  ? AppColors.success
                                  : AppColors.danger,
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: Text(
                                profit >= 0
                                    ? l10n.t('Gross profit', 'निव्वळ नफा')
                                    : l10n.t('Gross loss', 'निव्वळ तोटा'),
                                style: theme.textTheme.titleMedium,
                              ),
                            ),
                            MoneyText(
                              profit.abs(),
                              size: 24,
                              color: profit >= 0
                                  ? AppColors.success
                                  : AppColors.danger,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        l10n.t(
                          '${data.from.year}–${data.to.year} · '
                              'Opening and closing stock include all warehouses.',
                          '${data.from.year}–${data.to.year} · '
                              'प्रारंभिक आणि अखेरच्या साठ्यात सर्व गोदामे समाविष्ट.',
                        ),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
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

class _ReportLine extends StatelessWidget {
  const _ReportLine({
    required this.label,
    required this.value,
    this.strong = false,
    this.bordered = false,
  });

  final String label;
  final int value;
  final bool strong;
  final bool bordered;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xl,
        vertical: AppSpacing.md,
      ),
      decoration: bordered
          ? BoxDecoration(
              border: Border(
                top: BorderSide(color: theme.colorScheme.outlineVariant),
                bottom: BorderSide(color: theme.colorScheme.outlineVariant),
              ),
              color: theme.colorScheme.surfaceContainerLow,
            )
          : null,
      child: Row(
        children: <Widget>[
          Expanded(
            child: Text(
              label,
              style:
                  (strong
                          ? theme.textTheme.titleSmall
                          : theme.textTheme.bodyMedium)
                      ?.copyWith(
                        fontWeight: strong ? FontWeight.w800 : FontWeight.w500,
                      ),
            ),
          ),
          MoneyText(
            value,
            size: strong ? 16 : 14,
            weight: strong ? FontWeight.w800 : FontWeight.w600,
          ),
        ],
      ),
    );
  }
}

class ProfitLossPage extends ConsumerStatefulWidget {
  const ProfitLossPage({super.key});

  @override
  ConsumerState<ProfitLossPage> createState() => _ProfitLossPageState();
}

class _ProfitLossPageState extends ConsumerState<ProfitLossPage> {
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
    final report = ref.watch(profitAndLossProvider((from: _from, to: _to)));

    return SingleChildScrollView(
      key: const Key('profit-loss-page'),
      padding: context.pagePadding,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1000),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              PageHeader(
                eyebrow: l10n.t('Financial reports', 'आर्थिक अहवाल'),
                title: l10n.t('Profit & loss', 'नफा आणि तोटा'),
                subtitle: l10n.t(
                  'Income and expenses from the ledger. Gross profit is '
                      'reported separately in the trading account.',
                  'खतावणीतील उत्पन्न आणि खर्च. निव्वळ नफा व्यापार खात्यात स्वतंत्रपणे '
                      'दाखवला जातो.',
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
              AsyncPanel<ProfitAndLossReport>(
                value: report,
                onRetry: () => ref.invalidate(
                  profitAndLossProvider((from: _from, to: _to)),
                ),
                builder: (data) {
                  final profit = data.netProfitPaise;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      _AccountTable(
                        title: l10n.t('Income', 'उत्पन्न'),
                        rows: data.income,
                        totalPaise: data.totalIncomePaise,
                        emptyMessage: l10n.t(
                          'No income in this period.',
                          'या कालावधीत उत्पन्न नाही.',
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      _AccountTable(
                        title: l10n.t('Expenses', 'खर्च'),
                        rows: data.expenses,
                        totalPaise: data.totalExpensesPaise,
                        emptyMessage: l10n.t(
                          'No expenses in this period.',
                          'या कालावधीत खर्च नाही.',
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      AppCard(
                        color: profit >= 0
                            ? AppColors.success.withValues(alpha: 0.08)
                            : AppColors.danger.withValues(alpha: 0.08),
                        borderColor: profit >= 0
                            ? AppColors.success.withValues(alpha: 0.4)
                            : AppColors.danger.withValues(alpha: 0.4),
                        child: Row(
                          children: <Widget>[
                            Icon(
                              profit >= 0
                                  ? Icons.account_balance_wallet_outlined
                                  : Icons.warning_amber_rounded,
                              size: 24,
                              color: profit >= 0
                                  ? AppColors.success
                                  : AppColors.danger,
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: Text(
                                profit >= 0
                                    ? l10n.t('Net profit', 'निव्वळ नफा')
                                    : l10n.t('Net loss', 'निव्वळ तोटा'),
                                style: theme.textTheme.titleMedium,
                              ),
                            ),
                            MoneyText(
                              profit.abs(),
                              size: 23,
                              color: profit >= 0
                                  ? AppColors.success
                                  : AppColors.danger,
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

class _AccountTable extends StatelessWidget {
  const _AccountTable({
    required this.title,
    required this.rows,
    required this.totalPaise,
    required this.emptyMessage,
  });

  final String title;
  final List<AccountBalanceRow> rows;
  final int totalPaise;
  final String emptyMessage;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: SectionHeader(
              title: title,
              trailing: MoneyText(totalPaise, size: 15),
            ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: ReportTable(
              minWidth: 520,
              emptyMessage: emptyMessage,
              columns: const <ReportColumn>[
                ReportColumn('Code', flex: 1.2),
                ReportColumn('Account', flex: 4),
                ReportColumn('Balance', flex: 1.6, numeric: true),
              ],
              rows: <List<Widget>>[
                for (final row in rows)
                  <Widget>[
                    Text(row.code),
                    Text(
                      row.name,
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(formatMoney(row.balancePaise)),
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
                    l10n.t('Total $title', 'एकूण $title'),
                    style: theme.textTheme.titleSmall,
                  ),
                ),
                MoneyText(totalPaise, size: 15),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class BalanceSheetPage extends ConsumerStatefulWidget {
  const BalanceSheetPage({super.key});

  @override
  ConsumerState<BalanceSheetPage> createState() => _BalanceSheetPageState();
}

class _BalanceSheetPageState extends ConsumerState<BalanceSheetPage> {
  late DateTime _asOf;

  @override
  void initState() {
    super.initState();
    _asOf = DateTime.now();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final report = ref.watch(balanceSheetProvider(_asOf));

    return SingleChildScrollView(
      key: const Key('balance-sheet-page'),
      padding: context.pagePadding,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1000),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              PageHeader(
                eyebrow: l10n.t('Financial reports', 'आर्थिक अहवाल'),
                title: l10n.t('Balance sheet', 'ताळेबंद'),
                subtitle: l10n.t(
                  'Assets, liabilities and equity at a point in time. '
                      'Current-year profit is included in equity.',
                  'ठराविक तारखेला मालमत्ता, दायित्वे आणि भांडवल. चालू वर्षाचा नफा '
                      'भांडवलात समाविष्ट.',
                ),
                actions: <Widget>[
                  SizedBox(
                    width: 190,
                    child: DateField(
                      label: l10n.t('As of', 'या तारखेपर्यंत'),
                      value: _asOf,
                      onChanged: (value) => setState(() => _asOf = value),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xl),
              AsyncPanel<BalanceSheetReport>(
                value: report,
                onRetry: () => ref.invalidate(balanceSheetProvider(_asOf)),
                builder: (data) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final assets = _BalanceSection(
                            title: l10n.t('Assets', 'मालमत्ता'),
                            rows: data.assets,
                            totalPaise: data.totalAssetsPaise,
                          );
                          final funding = Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: <Widget>[
                              _BalanceSection(
                                title: l10n.t('Liabilities', 'दायित्वे'),
                                rows: data.liabilities,
                                totalPaise: data.totalLiabilitiesPaise,
                              ),
                              const SizedBox(height: AppSpacing.lg),
                              _BalanceSection(
                                title: l10n.t('Equity', 'भांडवल'),
                                rows: data.equity,
                                totalPaise: data.totalEquityPaise,
                                includeProfit: true,
                                profitPaise: data.netProfitPaise,
                              ),
                            ],
                          );
                          if (constraints.maxWidth >= 760) {
                            return Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Expanded(child: assets),
                                const SizedBox(width: AppSpacing.lg),
                                Expanded(child: funding),
                              ],
                            );
                          }
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: <Widget>[
                              assets,
                              const SizedBox(height: AppSpacing.lg),
                              funding,
                            ],
                          );
                        },
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      AppCard(
                        color: data.isBalanced
                            ? AppColors.success.withValues(alpha: 0.08)
                            : AppColors.danger.withValues(alpha: 0.08),
                        borderColor: data.isBalanced
                            ? AppColors.success.withValues(alpha: 0.4)
                            : AppColors.danger.withValues(alpha: 0.4),
                        child: Row(
                          children: <Widget>[
                            Icon(
                              data.isBalanced
                                  ? Icons.verified_rounded
                                  : Icons.error_outline_rounded,
                              size: 22,
                              color: data.isBalanced
                                  ? AppColors.success
                                  : AppColors.danger,
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: Text(
                                data.isBalanced
                                    ? l10n.t(
                                        'Assets equal liabilities plus equity.',
                                        'मालमत्ता = दायित्वे + भांडवल.',
                                      )
                                    : l10n.t(
                                        'Difference: ${formatMoney(data.differencePaise)}',
                                        'फरक: ${formatMoney(data.differencePaise)}',
                                      ),
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            AppBadge(
                              label: formatDate(data.asOf),
                              tone: AppBadgeTone.neutral,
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

class _BalanceSection extends StatelessWidget {
  const _BalanceSection({
    required this.title,
    required this.rows,
    required this.totalPaise,
    this.includeProfit = false,
    this.profitPaise = 0,
  });

  final String title;
  final List<AccountBalanceRow> rows;
  final int totalPaise;
  final bool includeProfit;
  final int profitPaise;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: SectionHeader(title: title),
          ),
          const Divider(height: 1),
          if (rows.isEmpty && !includeProfit)
            Padding(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: Text(
                l10n.t('No balances.', 'शिल्लक नाही.'),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                children: <Widget>[
                  for (final row in rows)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 5),
                      child: Row(
                        children: <Widget>[
                          Expanded(
                            child: Text(
                              row.name,
                              style: theme.textTheme.bodySmall,
                            ),
                          ),
                          Text(
                            formatMoney(row.balancePaise),
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  if (includeProfit)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 5),
                      child: Row(
                        children: <Widget>[
                          Expanded(
                            child: Text(
                              l10n.t('Profit for the period', 'कालावधीचा नफा'),
                              style: theme.textTheme.bodySmall?.copyWith(
                                fontStyle: FontStyle.italic,
                              ),
                            ),
                          ),
                          Text(
                            formatMoney(profitPaise),
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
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
                    l10n.t('Total $title', 'एकूण $title'),
                    style: theme.textTheme.titleSmall,
                  ),
                ),
                MoneyText(totalPaise, size: 15),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
