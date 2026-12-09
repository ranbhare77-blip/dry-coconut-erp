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

class AccountingPage extends ConsumerWidget {
  const AccountingPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final now = DateTime.now();
    final from = financialYearStart(now);
    final dashboard = ref.watch(dashboardProvider);
    final journals = ref.watch(journalEntriesProvider((from: from, to: now)));

    return SingleChildScrollView(
      key: const Key('accounting-page'),
      padding: context.pagePadding,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1240),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              PageHeader(
                eyebrow: l10n.t('Finance', 'वित्त'),
                title: l10n.navAccounting,
                subtitle: l10n.t(
                  'Receipts, payments, expenses and the double-entry ledger in '
                      'one place. Cash and bank balances come from posted journals.',
                  'जमा, देयके, खर्च आणि दुहेरी-नोंद खतावणी एकाच ठिकाणी. रोख आणि बँक '
                      'शिल्लक नोंदवलेल्या जर्नलवरून येते.',
                ),
                actions: <Widget>[
                  OutlinedButton.icon(
                    onPressed: () => context.go(AppRoutes.accounts),
                    icon: const Icon(Icons.menu_book_outlined, size: 18),
                    label: Text(l10n.t('Chart of accounts', 'खाते यादी')),
                  ),
                  FilledButton.icon(
                    onPressed: () => context.go(AppRoutes.journals),
                    icon: const Icon(Icons.swap_vert_rounded, size: 18),
                    label: Text(l10n.t('Journal entries', 'जर्नल नोंदी')),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xl),
              dashboard.when(
                data: (snapshot) => ResponsiveGrid(
                  compactColumns: 1,
                  mediumColumns: 2,
                  expandedColumns: 4,
                  children: <Widget>[
                    _SummaryTile(
                      icon: Icons.account_balance_outlined,
                      label: l10n.t('Cash & bank', 'रोख आणि बँक'),
                      value: formatMoney(snapshot.cashBankPaise),
                      tone: AppBadgeTone.info,
                    ),
                    _SummaryTile(
                      icon: Icons.call_received_rounded,
                      label: l10n.t('Receivables', 'वसुली बाकी'),
                      value: formatMoney(snapshot.receivablesPaise),
                      tone: AppBadgeTone.success,
                    ),
                    _SummaryTile(
                      icon: Icons.call_made_rounded,
                      label: l10n.t('Payables', 'देय बाकी'),
                      value: formatMoney(snapshot.payablesPaise),
                      tone: AppBadgeTone.warning,
                    ),
                    _SummaryTile(
                      icon: Icons.fact_check_outlined,
                      label: l10n.t('Pending approvals', 'प्रलंबित मंजुरी'),
                      value: '${snapshot.pendingApprovals}',
                      tone: snapshot.pendingApprovals > 0
                          ? AppBadgeTone.danger
                          : AppBadgeTone.success,
                    ),
                  ],
                ),
                loading: () => const SizedBox(
                  height: 120,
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
                title: l10n.t('Voucher books', 'व्हाउचर वह्या'),
                subtitle: l10n.t(
                  'Approved vouchers post immediately; others wait for approval.',
                  'मंजूर व्हाउचर लगेच नोंदतात; इतर मंजुरीची वाट पाहतात.',
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              ResponsiveGrid(
                compactColumns: 1,
                mediumColumns: 2,
                expandedColumns: 3,
                children: <Widget>[
                  _NavTile(
                    icon: Icons.call_received_rounded,
                    title: l10n.t('Receipts', 'जमा'),
                    subtitle: l10n.t(
                      'Money received from customers',
                      'ग्राहकांकडून मिळालेली रक्कम',
                    ),
                    onTap: () => context.go(AppRoutes.receipts),
                  ),
                  _NavTile(
                    icon: Icons.call_made_rounded,
                    title: l10n.t('Payments', 'देयके'),
                    subtitle: l10n.t(
                      'Money paid to suppliers',
                      'पुरवठादारांना दिलेली रक्कम',
                    ),
                    onTap: () => context.go(AppRoutes.payments),
                  ),
                  _NavTile(
                    icon: Icons.receipt_outlined,
                    title: l10n.t('Expenses', 'खर्च'),
                    subtitle: l10n.t(
                      'Operating costs with GST input credit',
                      'जीएसटी आदान जमासह परिचालन खर्च',
                    ),
                    onTap: () => context.go(AppRoutes.expenses),
                  ),
                  _NavTile(
                    icon: Icons.swap_vert_rounded,
                    title: l10n.t('Manual journals', 'मॅन्युअल जर्नल'),
                    subtitle: l10n.t(
                      'Balanced adjustments and corrections',
                      'संतुलित दुरुस्ती आणि सुधारणा',
                    ),
                    onTap: () => context.go(AppRoutes.journals),
                  ),
                  _NavTile(
                    icon: Icons.menu_book_outlined,
                    title: l10n.t('Chart of accounts', 'खाते यादी'),
                    subtitle: l10n.t(
                      'Accounts, treasury and ledgers',
                      'खाती, तिजोरी आणि खतावण्या',
                    ),
                    onTap: () => context.go(AppRoutes.accounts),
                  ),
                  _NavTile(
                    icon: Icons.fact_check_outlined,
                    title: l10n.t('Approvals', 'मंजुरी'),
                    subtitle: l10n.t(
                      'Documents and vouchers awaiting review',
                      'पुनरावलोकनाची वाट पाहणारी कागदपत्रे आणि व्हाउचर',
                    ),
                    onTap: () => context.go(AppRoutes.approvals),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xl),
              AppCard(
                padding: EdgeInsets.zero,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Padding(
                      padding: const EdgeInsets.all(AppSpacing.xl),
                      child: SectionHeader(
                        title: l10n.t('Recent postings', 'अलीकडील नोंदी'),
                        subtitle: l10n.t(
                          'Newest journal entries for the current financial year.',
                          'चालू आर्थिक वर्षातील नवीनतम जर्नल नोंदी.',
                        ),
                        trailing: TextButton(
                          onPressed: () => context.go(AppRoutes.journals),
                          child: Text(l10n.t('View all', 'सर्व पहा')),
                        ),
                      ),
                    ),
                    const Divider(height: 1),
                    journals.when(
                      data: (rows) {
                        if (rows.isEmpty) {
                          return Padding(
                            padding: const EdgeInsets.all(AppSpacing.xxl),
                            child: EmptyState(
                              icon: Icons.menu_book_outlined,
                              title: l10n.t(
                                'No postings yet',
                                'अजून नोंदी नाहीत',
                              ),
                              message: l10n.t(
                                'Approve a purchase, sale or voucher to create the '
                                    'first journal entry.',
                                'पहिली जर्नल नोंद तयार करण्यासाठी खरेदी, विक्री किंवा '
                                    'व्हाउचर मंजूर करा.',
                              ),
                            ),
                          );
                        }
                        final visible = rows.take(6).toList(growable: false);
                        return Column(
                          children: <Widget>[
                            for (
                              var index = 0;
                              index < visible.length;
                              index++
                            ) ...<Widget>[
                              _JournalRow(journal: visible[index]),
                              if (index != visible.length - 1)
                                const Divider(height: 1),
                            ],
                          ],
                        );
                      },
                      loading: () => const Padding(
                        padding: EdgeInsets.all(AppSpacing.xxl),
                        child: Center(child: CircularProgressIndicator()),
                      ),
                      error: (error, stackTrace) => Padding(
                        padding: const EdgeInsets.all(AppSpacing.xl),
                        child: Text(
                          l10n.t(
                            'Could not load journals: $error',
                            'जर्नल लोड होऊ शकले नाहीत: $error',
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              AppCard(
                color: theme.colorScheme.surfaceContainerLow,
                child: Row(
                  children: <Widget>[
                    Icon(
                      Icons.lock_outline_rounded,
                      size: 18,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        l10n.t(
                          'Approved records are never edited or deleted. '
                              'Cancelling a posted document creates a reversing '
                              'journal and opposite stock movement.',
                          'मंजूर नोंदी कधीही बदलल्या किंवा हटवल्या जात नाहीत. नोंदवलेले '
                              'कागदपत्र रद्द केल्यास उलट जर्नल आणि विरुद्ध साठा हालचाल तयार होते.',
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
          ),
        ),
      ),
    );
  }
}

class _SummaryTile extends StatelessWidget {
  const _SummaryTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.tone,
  });

  final IconData icon;
  final String label;
  final String value;
  final AppBadgeTone tone;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AppCard(
      child: Row(
        children: <Widget>[
          Container(
            width: 42,
            height: 42,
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
                    size: 20,
                    weight: FontWeight.w800,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
              ],
            ),
          ),
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: switch (tone) {
                AppBadgeTone.success => AppColors.success,
                AppBadgeTone.warning => AppColors.warning,
                AppBadgeTone.danger => AppColors.danger,
                AppBadgeTone.info => AppColors.info,
                _ => theme.colorScheme.outline,
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _NavTile extends StatelessWidget {
  const _NavTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AppCard(
      onTap: onTap,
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

class _JournalRow extends StatelessWidget {
  const _JournalRow({required this.journal});

  final JournalEntry journal;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xl,
        vertical: AppSpacing.md,
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  journal.voucherNumber,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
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
          MoneyText(journal.total.paise, size: 13.5),
          const SizedBox(width: AppSpacing.xs),
          if (journal.sourceType == 'manual')
            AppBadge(
              label: l10n.t('Manual', 'मॅन्युअल'),
              tone: AppBadgeTone.info,
            ),
        ],
      ),
    );
  }
}
