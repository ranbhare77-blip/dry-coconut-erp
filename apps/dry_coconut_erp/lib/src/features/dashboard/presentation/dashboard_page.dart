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
import '../../auth/application/session_controller.dart';
import '../../documents/presentation/document_editor_dialog.dart';

class DashboardPage extends ConsumerWidget {
  const DashboardPage({super.key});

  Future<void> _createDocument(
    BuildContext context,
    WidgetRef ref,
    DocumentType type,
  ) async {
    final saved = await showDocumentEditor(context, type: type);
    if (saved == true) {
      ref.invalidate(dashboardProvider);
      ref.invalidate(pendingApprovalProvider);
      ref.invalidate(documentsProvider);
      ref.invalidate(stockProvider(null));
      ref.invalidate(partyBalancesProvider(null));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final snapshot = ref.watch(dashboardProvider);
    final company =
        ref.watch(companyProvider).valueOrNull ?? CompanyProfile.empty;
    final actor = ref.watch(sessionControllerProvider).valueOrNull?.currentUser;
    final canSell = actor?.can(AppPermission.createSales) ?? false;
    final canBuy = actor?.can(AppPermission.createPurchase) ?? false;

    return AsyncPanel<DashboardSnapshot>(
      value: snapshot,
      onRetry: () => ref.invalidate(dashboardProvider),
      builder: (data) {
        return SingleChildScrollView(
          key: const Key('dashboard-page'),
          padding: context.pagePadding,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1440),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  PageHeader(
                    eyebrow: l10n.t('Operations overview', 'कार्यांचा आढावा'),
                    title: l10n.t('Business overview', 'व्यवसायाचा आढावा'),
                    subtitle: l10n.t(
                      'Live stock, sales and accounting figures from the local '
                          'workspace. Every figure is posted double-entry.',
                      'स्थानिक कार्यक्षेत्रातील प्रत्यक्ष साठा, विक्री आणि हिशोबाचे आकडे. '
                          'प्रत्येक आकडा दुहेरी-नोंदीने नोंदलेला आहे.',
                    ),
                    actions: <Widget>[
                      if (data.pendingApprovals > 0)
                        OutlinedButton.icon(
                          onPressed: () => context.go(AppRoutes.approvals),
                          icon: const Icon(Icons.fact_check_outlined, size: 18),
                          label: Text(
                            l10n.t(
                              '${data.pendingApprovals} pending',
                              '${data.pendingApprovals} प्रलंबित',
                            ),
                          ),
                        ),
                      if (canBuy)
                        OutlinedButton.icon(
                          key: const Key('dashboard-new-purchase'),
                          onPressed: () => _createDocument(
                            context,
                            ref,
                            DocumentType.purchase,
                          ),
                          icon: const Icon(Icons.add_rounded, size: 18),
                          label: Text(l10n.t('New purchase', 'नवीन खरेदी')),
                        ),
                      if (canSell)
                        FilledButton.icon(
                          key: const Key('dashboard-new-sale'),
                          onPressed: () =>
                              _createDocument(context, ref, DocumentType.sale),
                          icon: const Icon(Icons.add_rounded, size: 18),
                          label: Text(l10n.t('New sale', 'नवीन विक्री')),
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  _HeroPanel(snapshot: data, company: company, actor: actor),
                  const SizedBox(height: AppSpacing.xl),
                  _KpiGrid(snapshot: data),
                  const SizedBox(height: AppSpacing.xl),
                  _QuickActions(
                    canBuy: canBuy,
                    canSell: canSell,
                    actor: actor,
                    onCreate: (type) => _createDocument(context, ref, type),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  const _StockTipBanner(),
                  const SizedBox(height: AppSpacing.xl),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final recent = _RecentDocuments(snapshot: data);
                      final side = _SidePanels(
                        snapshot: data,
                        company: company,
                      );
                      if (constraints.maxWidth >= 1060) {
                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Expanded(flex: 3, child: recent),
                            const SizedBox(width: AppSpacing.xl),
                            Expanded(flex: 2, child: side),
                          ],
                        );
                      }
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          recent,
                          const SizedBox(height: AppSpacing.xl),
                          side,
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _HeroPanel extends StatelessWidget {
  const _HeroPanel({
    required this.snapshot,
    required this.company,
    required this.actor,
  });

  final DashboardSnapshot snapshot;
  final CompanyProfile company;
  final AppUser? actor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = AppLocalizations.of(context);
    final companyName = company.displayName.isEmpty
        ? l10n.appName
        : company.displayName;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: AppRadii.card,
        border: Border.all(color: scheme.outlineVariant),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: AppColors.green.withValues(
              alpha: theme.brightness == Brightness.dark ? 0.2 : 0.06,
            ),
            blurRadius: 28,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: AppRadii.card,
        child: Stack(
          children: <Widget>[
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: <Color>[scheme.surface, scheme.surfaceContainerLow],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
              ),
            ),
            Positioned(
              right: -90,
              top: -110,
              child: Container(
                width: 320,
                height: 320,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: <Color>[
                      AppColors.lime.withValues(
                        alpha: theme.brightness == Brightness.dark
                            ? 0.18
                            : 0.55,
                      ),
                      AppColors.lime.withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.xxl),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final wide = constraints.maxWidth >= 820;
                  final greeting = Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          const BrandMark(size: 28),
                          const SizedBox(width: AppSpacing.sm),
                          Text(
                            companyName.toUpperCase(),
                            style: AppTypography.style(
                              size: 10,
                              weight: FontWeight.w800,
                              color: scheme.primary,
                              letterSpacing: 1.4,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      Text(
                        actor == null
                            ? l10n.t(
                                'Your trading workspace',
                                'तुमचे व्यापारी कार्यक्षेत्र',
                              )
                            : l10n.t(
                                'Hello, ${actor!.name.split(' ').first}.',
                                'नमस्कार, ${actor!.name.split(' ').first}.',
                              ),
                        style: AppTypography.style(
                          size: wide ? 28 : 22,
                          weight: FontWeight.w800,
                          color: scheme.onSurface,
                          letterSpacing: wide ? -0.6 : -0.3,
                          height: 1.15,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 560),
                        child: Text(
                          l10n.t(
                            'Here is a complete overview of today\'s business.',
                            'आजच्या व्यवसायाचा संपूर्ण आढावा येथे मिळेल.',
                          ),
                          style: AppTypography.style(
                            size: 13,
                            weight: FontWeight.w500,
                            color: scheme.onSurfaceVariant,
                            height: 1.55,
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.sm,
                        children: <Widget>[
                          _HeroChip(
                            icon: Icons.scale_outlined,
                            label: l10n.t(
                              'KG · Pieces · Bags',
                              'किलो · नग · गोणी',
                            ),
                          ),
                          _HeroChip(
                            icon: Icons.event_available_outlined,
                            label:
                                '${l10n.dashboardFinancialYear} ${snapshot.financialYear.label}',
                          ),
                          _HeroChip(
                            icon: Icons.wifi_off_rounded,
                            label: l10n.t(
                              'Local & offline',
                              'स्थानिक आणि ऑफलाइन',
                            ),
                          ),
                        ],
                      ),
                    ],
                  );

                  final summary = _HeroSummary(snapshot: snapshot);
                  if (!wide) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        greeting,
                        const SizedBox(height: AppSpacing.xl),
                        summary,
                      ],
                    );
                  }
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: <Widget>[
                      Expanded(child: greeting),
                      const SizedBox(width: AppSpacing.xxl),
                      SizedBox(width: 280, child: summary),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeroChip extends StatelessWidget {
  const _HeroChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
      decoration: BoxDecoration(
        color: scheme.surface.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(AppRadii.pill),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 14, color: scheme.primary),
          const SizedBox(width: 6),
          Text(
            label,
            style: AppTypography.style(
              size: 11.5,
              weight: FontWeight.w700,
              color: scheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroSummary extends StatelessWidget {
  const _HeroSummary({required this.snapshot});

  final DashboardSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context);
    final items = <(String, String, IconData)>[
      (
        l10n.t('Today sales', 'आजची विक्री'),
        formatMoney(snapshot.todaySalesPaise),
        Icons.trending_up_rounded,
      ),
      (
        l10n.t('Receivables', 'येणे'),
        formatMoney(snapshot.receivablesPaise),
        Icons.call_received_rounded,
      ),
      (
        l10n.t('Cash & bank', 'रोख आणि बँक'),
        formatMoney(snapshot.cashBankPaise),
        Icons.account_balance_outlined,
      ),
    ];
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: scheme.surface.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            l10n.t('At a glance', 'एका दृष्टिक्षेपात').toUpperCase(),
            style: AppTypography.style(
              size: 9,
              weight: FontWeight.w800,
              color: scheme.onSurfaceVariant,
              letterSpacing: 1.1,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          for (var index = 0; index < items.length; index++) ...<Widget>[
            Row(
              children: <Widget>[
                Icon(items[index].$3, size: 15, color: scheme.primary),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    items[index].$1,
                    style: AppTypography.style(
                      size: 11,
                      weight: FontWeight.w500,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
                Text(
                  items[index].$2,
                  style: AppTypography.style(
                    size: 12,
                    weight: FontWeight.w800,
                    color: scheme.onSurface,
                  ),
                ),
              ],
            ),
            if (index != items.length - 1) ...<Widget>[
              const SizedBox(height: AppSpacing.sm),
              Divider(color: scheme.outlineVariant, height: 1),
              const SizedBox(height: AppSpacing.sm),
            ],
          ],
        ],
      ),
    );
  }
}

class _KpiGrid extends StatelessWidget {
  const _KpiGrid({required this.snapshot});

  final DashboardSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final items = <(IconData, String, String, String, AppBadgeTone)>[
      (
        Icons.receipt_long_outlined,
        l10n.dashboardKpiTodaySales,
        formatMoney(snapshot.todaySalesPaise),
        l10n.t('Approved sales today', 'आजची मंजूर विक्री'),
        AppBadgeTone.success,
      ),
      (
        Icons.shopping_cart_outlined,
        l10n.dashboardKpiMonthPurchases,
        formatMoney(snapshot.monthPurchasesPaise),
        l10n.t('This month', 'या महिन्यात'),
        AppBadgeTone.orange,
      ),
      (
        Icons.inventory_2_outlined,
        l10n.dashboardKpiStockValue,
        formatMoney(snapshot.stockValuePaise),
        l10n.t('Weighted average cost', 'भारित सरासरी किंमत'),
        AppBadgeTone.info,
      ),
      (
        Icons.call_received_rounded,
        l10n.dashboardKpiReceivables,
        formatMoney(snapshot.receivablesPaise),
        l10n.t('Customer balances', 'ग्राहक शिल्लक'),
        AppBadgeTone.success,
      ),
      (
        Icons.call_made_rounded,
        l10n.dashboardKpiPayables,
        formatMoney(snapshot.payablesPaise),
        l10n.t('Supplier balances', 'पुरवठादार शिल्लक'),
        AppBadgeTone.warning,
      ),
      (
        Icons.account_balance_outlined,
        l10n.dashboardKpiCashBank,
        formatMoney(snapshot.cashBankPaise),
        l10n.t('Cash and bank accounts', 'रोख आणि बँक खाती'),
        AppBadgeTone.neutral,
      ),
    ];

    return ResponsiveGrid(
      compactColumns: 1,
      mediumColumns: 2,
      expandedColumns: 3,
      children: <Widget>[
        for (final item in items)
          _KpiCard(
            icon: item.$1,
            label: item.$2,
            value: item.$3,
            caption: item.$4,
          ),
      ],
    );
  }
}

class _KpiCard extends StatelessWidget {
  const _KpiCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.caption,
  });

  final IconData icon;
  final String label;
  final String value;
  final String caption;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.style(
                    size: 12,
                    weight: FontWeight.w600,
                    color: scheme.onSurfaceVariant,
                    height: 1.3,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: scheme.primaryContainer,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 17, color: scheme.primary),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            value,
            style: AppTypography.style(
              size: 25,
              weight: FontWeight.w800,
              color: scheme.onSurface,
              height: 1.15,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            caption,
            style: AppTypography.style(
              size: 12,
              weight: FontWeight.w500,
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickActions extends StatelessWidget {
  const _QuickActions({
    required this.canBuy,
    required this.canSell,
    required this.actor,
    required this.onCreate,
  });

  final bool canBuy;
  final bool canSell;
  final AppUser? actor;
  final ValueChanged<DocumentType> onCreate;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final canManagePayments = actor?.can(AppPermission.managePayments) ?? false;
    final canManageExpenses = actor?.can(AppPermission.manageExpenses) ?? false;
    final canManageStock = actor?.can(AppPermission.manageStock) ?? false;

    final actions = <Widget>[
      if (canBuy)
        _QuickAction(
          icon: Icons.shopping_cart_outlined,
          label: l10n.t('New purchase', 'नवीन खरेदी'),
          onTap: () => onCreate(DocumentType.purchase),
        ),
      if (canSell)
        _QuickAction(
          icon: Icons.receipt_long_outlined,
          label: l10n.t('New sale', 'नवीन विक्री'),
          onTap: () => onCreate(DocumentType.sale),
        ),
      if (canManagePayments)
        _QuickAction(
          icon: Icons.call_received_rounded,
          label: l10n.t('Receive payment', 'देयक जमा'),
          onTap: () => context.go(AppRoutes.accounting),
        ),
      if (canManagePayments)
        _QuickAction(
          icon: Icons.call_made_rounded,
          label: l10n.t('Pay supplier', 'पुरवठादारास देयक'),
          onTap: () => context.go(AppRoutes.accounting),
        ),
      if (canManageExpenses)
        _QuickAction(
          icon: Icons.receipt_outlined,
          label: l10n.t('Record expense', 'खर्च नोंदवा'),
          onTap: () => context.go(AppRoutes.accounting),
        ),
      if (canManageStock)
        _QuickAction(
          icon: Icons.tune_rounded,
          label: l10n.t('Adjust stock', 'साठा दुरुस्ती'),
          onTap: () => context.go(AppRoutes.inventory),
        ),
    ];
    if (actions.isEmpty) {
      return const SizedBox.shrink();
    }
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          SectionHeader(
            dense: true,
            title: l10n.t('Quick actions', 'त्वरित कृती'),
            subtitle: l10n.t('One click', 'एक क्लिकमध्ये'),
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: actions,
          ),
        ],
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: 158,
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.lg,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(icon, size: 22, color: scheme.primary),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  style: AppTypography.style(
                    size: 13,
                    weight: FontWeight.w700,
                    color: scheme.onSurface,
                    height: 1.2,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Light-green tip banner shown under quick actions, as in the reference UI.
class _StockTipBanner extends StatelessWidget {
  const _StockTipBanner();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: scheme.primaryContainer.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(
            Icons.lightbulb_outline_rounded,
            size: 20,
            color: scheme.primary,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              l10n.t(
                'After every purchase and sale the stock ledger updates '
                    'automatically. Use owner approval to change a posted entry.',
                'प्रत्येक Purchase आणि Sale नंतर Stock Ledger आपोआप अपडेट होतो. '
                    'चुकीची नोंद बदलण्यासाठी Owner Approval वापरा.',
              ),
              style: AppTypography.style(
                size: 12.5,
                weight: FontWeight.w600,
                color: scheme.onSurface,
                height: 1.45,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RecentDocuments extends StatelessWidget {
  const _RecentDocuments({required this.snapshot});

  final DashboardSnapshot snapshot;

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
              title: l10n.t('Recent documents', 'अलीकडील कागदपत्रे'),
              subtitle: l10n.t(
                'Latest approved purchase, sale and return documents.',
                'अलीकडील मंजूर खरेदी, विक्री आणि परत कागदपत्रे.',
              ),
              trailing: TextButton(
                onPressed: () => context.go(AppRoutes.sales),
                child: Text(l10n.t('View all', 'सर्व पहा')),
              ),
            ),
          ),
          const Divider(height: 1),
          if (snapshot.recentDocuments.isEmpty)
            Padding(
              padding: const EdgeInsets.all(AppSpacing.xxl),
              child: EmptyState(
                icon: Icons.receipt_long_outlined,
                title: l10n.t(
                  'No posted documents',
                  'नोंदवलेली कागदपत्रे नाहीत',
                ),
                message: l10n.t(
                  'Approved purchases and sales will appear here.',
                  'मंजूर खरेदी आणि विक्री येथे दिसतील.',
                ),
              ),
            )
          else
            for (
              var index = 0;
              index < snapshot.recentDocuments.length;
              index++
            )
              InkWell(
                onTap: () => context.go(
                  AppRoutes.documentDetail(snapshot.recentDocuments[index].id),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xl,
                    vertical: AppSpacing.md,
                  ),
                  child: Row(
                    children: <Widget>[
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surfaceContainerLow,
                          borderRadius: BorderRadius.circular(AppRadii.sm),
                          border: Border.all(
                            color: theme.colorScheme.outlineVariant,
                          ),
                        ),
                        child: Icon(
                          documentIcon(snapshot.recentDocuments[index].type),
                          size: 18,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              snapshot.recentDocuments[index].displayNumber,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              '${snapshot.recentDocuments[index].partyName} · '
                              '${formatDate(snapshot.recentDocuments[index].date)}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      MoneyText(
                        snapshot.recentDocuments[index].totalPaise,
                        size: 13.5,
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Icon(
                        Icons.chevron_right_rounded,
                        size: 18,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ],
                  ),
                ),
              ),
        ],
      ),
    );
  }
}

class _SidePanels extends StatelessWidget {
  const _SidePanels({required this.snapshot, required this.company});

  final DashboardSnapshot snapshot;
  final CompanyProfile company;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final setup = <(String, bool, String)>[
      (
        l10n.t('Company profile', 'कंपनी प्रोफाइल'),
        company.isConfigured,
        AppRoutes.companySettings,
      ),
      (
        l10n.t('Products', 'उत्पादने'),
        snapshot.stockValuePaise > 0,
        AppRoutes.products,
      ),
      (
        l10n.t('Customers and suppliers', 'ग्राहक आणि पुरवठादार'),
        snapshot.receivablesPaise > 0 || snapshot.payablesPaise > 0,
        AppRoutes.customers,
      ),
      (
        l10n.t('First sale', 'पहिली विक्री'),
        snapshot.todaySalesPaise > 0 || snapshot.recentDocuments.isNotEmpty,
        AppRoutes.sales,
      ),
    ];
    final completed = setup.where((item) => item.$2).length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              SectionHeader(
                title: l10n.dashboardChecklistTitle,
                subtitle: l10n.dashboardChecklistSubtitle,
                trailing: AppBadge(
                  label: '$completed/${setup.length}',
                  tone: completed == setup.length
                      ? AppBadgeTone.success
                      : AppBadgeTone.warning,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              for (var index = 0; index < setup.length; index++) ...<Widget>[
                InkWell(
                  onTap: () => context.go(setup[index].$3),
                  borderRadius: BorderRadius.circular(AppRadii.sm),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(
                      children: <Widget>[
                        Icon(
                          setup[index].$2
                              ? Icons.check_circle_rounded
                              : Icons.radio_button_unchecked_rounded,
                          size: 18,
                          color: setup[index].$2
                              ? AppColors.success
                              : theme.colorScheme.outline,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            setup[index].$1,
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        Icon(
                          Icons.chevron_right_rounded,
                          size: 16,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ],
                    ),
                  ),
                ),
                if (index != setup.length - 1) const Divider(height: 1),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              SectionHeader(
                title: l10n.t('Attention', 'लक्ष वेधणारे'),
                subtitle: l10n.t(
                  'Stock and approval items that need action.',
                  'साठा आणि मंजुरीच्या बाबी ज्यांना कृती हवी.',
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              _AttentionRow(
                icon: Icons.fact_check_outlined,
                label: l10n.t('Pending approvals', 'प्रलंबित मंजुरी'),
                value: '${snapshot.pendingApprovals}',
                tone: snapshot.pendingApprovals > 0
                    ? AppBadgeTone.warning
                    : AppBadgeTone.success,
                onTap: () => context.go(AppRoutes.approvals),
              ),
              _AttentionRow(
                icon: Icons.inventory_2_outlined,
                label: l10n.t('Low-stock items', 'कमी साठा वस्तू'),
                value: '${snapshot.lowStockCount}',
                tone: snapshot.lowStockCount > 0
                    ? AppBadgeTone.danger
                    : AppBadgeTone.success,
                onTap: () => context.go(AppRoutes.inventory),
              ),
              _AttentionRow(
                icon: Icons.percent_rounded,
                label: l10n.t('GST reports', 'जीएसटी अहवाल'),
                value: l10n.t('Open', 'उघडा'),
                tone: AppBadgeTone.info,
                onTap: () => context.go(AppRoutes.gst),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _AttentionRow extends StatelessWidget {
  const _AttentionRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.tone,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final AppBadgeTone tone;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadii.sm),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: <Widget>[
            Icon(icon, size: 17, color: theme.colorScheme.onSurfaceVariant),
            const SizedBox(width: AppSpacing.sm),
            Expanded(child: Text(label, style: theme.textTheme.bodySmall)),
            AppBadge(label: value, tone: tone),
          ],
        ),
      ),
    );
  }
}
