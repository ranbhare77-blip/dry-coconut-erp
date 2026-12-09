import 'package:erp_core/erp_core.dart';
import 'package:erp_ui/erp_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/app_router.dart';
import '../../../core/providers/data_providers.dart';
import '../../../localization/app_localizations.dart';
import '../../../localization/formatters.dart';
import '../../../widgets/common.dart';

class ReportsHubPage extends ConsumerWidget {
  const ReportsHubPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final snapshot = ref.watch(dashboardProvider);

    return SingleChildScrollView(
      key: const Key('reports-page'),
      padding: context.pagePadding,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1240),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              PageHeader(
                eyebrow: l10n.t('Analysis', 'विश्लेषण'),
                title: l10n.navReports,
                subtitle: l10n.t(
                  'Every report is derived from posted double-entry journals, so '
                      'trading, profit and the balance sheet always reconcile.',
                  'प्रत्येक अहवाल नोंदवलेल्या दुहेरी-नोंद जर्नलवरून तयार होतो, त्यामुळे '
                      'व्यापार, नफा आणि ताळेबंद नेहमी जुळतात.',
                ),
                actions: <Widget>[
                  OutlinedButton.icon(
                    onPressed: () => context.go(AppRoutes.gst),
                    icon: const Icon(Icons.percent_rounded, size: 18),
                    label: Text(l10n.t('GST summary', 'जीएसटी सारांश')),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xl),
              snapshot.when(
                data: (data) => ResponsiveGrid(
                  compactColumns: 1,
                  mediumColumns: 2,
                  expandedColumns: 4,
                  children: <Widget>[
                    _MetricTile(
                      label: l10n.t('Inventory value', 'साठा मूल्य'),
                      value: formatMoney(data.stockValuePaise),
                      icon: Icons.inventory_2_outlined,
                    ),
                    _MetricTile(
                      label: l10n.t('Receivables', 'येणे'),
                      value: formatMoney(data.receivablesPaise),
                      icon: Icons.call_received_rounded,
                    ),
                    _MetricTile(
                      label: l10n.t('Payables', 'देणे'),
                      value: formatMoney(data.payablesPaise),
                      icon: Icons.call_made_rounded,
                    ),
                    _MetricTile(
                      label: l10n.t('Cash & bank', 'रोख आणि बँक'),
                      value: formatMoney(data.cashBankPaise),
                      icon: Icons.account_balance_outlined,
                    ),
                  ],
                ),
                loading: () => const SizedBox(
                  height: 110,
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (error, stackTrace) => AppCard(
                  child: Text(
                    l10n.t(
                      'Summary unavailable: $error',
                      'सारांश उपलब्ध नाही: $error',
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              SectionHeader(
                title: l10n.t('Financial statements', 'आर्थिक विवरणे'),
                subtitle: l10n.t(
                  'Drill into any statement for the selected period.',
                  'निवडलेल्या कालावधीसाठी कोणतेही विवरण उघडा.',
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              ResponsiveGrid(
                compactColumns: 1,
                mediumColumns: 2,
                expandedColumns: 3,
                children: <Widget>[
                  _ReportTile(
                    icon: Icons.balance_rounded,
                    title: l10n.t('Trial balance', 'ताळेबंद चाचणी'),
                    subtitle: l10n.t(
                      'Debit and credit totals for every account',
                      'प्रत्येक खात्याची नावे आणि जमा बेरीज',
                    ),
                    path: AppRoutes.trialBalance,
                  ),
                  _ReportTile(
                    icon: Icons.storefront_outlined,
                    title: l10n.t('Trading account', 'व्यापार खाते'),
                    subtitle: l10n.t(
                      'Sales, stock and gross profit by financial year',
                      'आर्थिक वर्षानुसार विक्री, साठा आणि निव्वळ नफा',
                    ),
                    path: AppRoutes.tradingAccount,
                  ),
                  _ReportTile(
                    icon: Icons.trending_up_rounded,
                    title: l10n.t('Profit & loss', 'नफा आणि तोटा'),
                    subtitle: l10n.t(
                      'Income and expense accounts with net profit',
                      'उत्पन्न आणि खर्च खाती, निव्वळ नफ्यासह',
                    ),
                    path: AppRoutes.profitLoss,
                  ),
                  _ReportTile(
                    icon: Icons.account_balance_outlined,
                    title: l10n.t('Balance sheet', 'ताळेबंद'),
                    subtitle: l10n.t(
                      'Assets, liabilities and equity as of a date',
                      'ठराविक तारखेला मालमत्ता, दायित्वे आणि भांडवल',
                    ),
                    path: AppRoutes.balanceSheet,
                  ),
                  _ReportTile(
                    icon: Icons.receipt_long_outlined,
                    title: l10n.t('Outstanding', 'बाकी'),
                    subtitle: l10n.t(
                      'Unpaid customer invoices and supplier bills',
                      'न भरलेली ग्राहक बीजके आणि पुरवठादार बिले',
                    ),
                    path: AppRoutes.outstanding,
                  ),
                  _ReportTile(
                    icon: Icons.percent_rounded,
                    title: l10n.t('GST summary', 'जीएसटी सारांश'),
                    subtitle: l10n.t(
                      'Output tax, input credit and net payable',
                      'जावक कर, आदान जमा आणि निव्वळ देय',
                    ),
                    path: AppRoutes.gst,
                  ),
                  _ReportTile(
                    icon: Icons.event_available_outlined,
                    title: l10n.t('Financial years', 'आर्थिक वर्षे'),
                    subtitle: l10n.t(
                      'Open and close accounting periods',
                      'लेखा कालावधी उघडा आणि बंद करा',
                    ),
                    path: AppRoutes.financialYears,
                  ),
                  _ReportTile(
                    icon: Icons.menu_book_outlined,
                    title: l10n.t('General ledger', 'सामान्य खतावणी'),
                    subtitle: l10n.t(
                      'Account statements with running balances',
                      'चालू शिल्लकीसह खाते विवरण',
                    ),
                    path: AppRoutes.accounts,
                  ),
                  _ReportTile(
                    icon: Icons.fact_check_outlined,
                    title: l10n.t('Approvals', 'मंजुरी'),
                    subtitle: l10n.t(
                      'Review documents and vouchers before posting',
                      'नोंदणीपूर्वी कागदपत्रे आणि व्हाउचर तपासा',
                    ),
                    path: AppRoutes.approvals,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AppCard(
      child: Row(
        children: <Widget>[
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: theme.colorScheme.primaryContainer,
              borderRadius: BorderRadius.circular(AppRadii.md),
            ),
            child: Icon(icon, size: 20, color: theme.colorScheme.primary),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  label,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: AppTypography.style(
                    size: 19,
                    weight: FontWeight.w800,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ReportTile extends StatelessWidget {
  const _ReportTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.path,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String path;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AppCard(
      onTap: () => context.go(path),
      child: Row(
        children: <Widget>[
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(AppRadii.md),
              border: Border.all(color: theme.colorScheme.outlineVariant),
            ),
            child: Icon(
              icon,
              size: 21,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(title, style: theme.textTheme.titleSmall),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          Icon(
            Icons.chevron_right_rounded,
            size: 20,
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ],
      ),
    );
  }
}
