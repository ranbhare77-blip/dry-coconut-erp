import 'package:erp_core/erp_core.dart';
import 'package:erp_ui/erp_ui.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/app_router.dart';
import '../../../core/config/app_config.dart';
import '../../../localization/app_localizations.dart';

class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final financialYear = FinancialYear.forDate(DateTime.now());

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
                eyebrow: l10n.dashboardEyebrow,
                title: l10n.dashboardTitle,
                subtitle: l10n.dashboardSubtitle,
                actions: <Widget>[
                  OutlinedButton.icon(
                    onPressed: () => context.go(AppRoutes.settings),
                    icon: const Icon(Icons.tune_rounded, size: 18),
                    label: Text(l10n.dashboardOpenSettings),
                  ),
                  FilledButton.icon(
                    onPressed: () => context.go(AppRoutes.modules),
                    icon: const Icon(Icons.grid_view_rounded, size: 18),
                    label: Text(l10n.dashboardExploreModules),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xl),
              _HeroPanel(financialYear: financialYear.label),
              const SizedBox(height: AppSpacing.xl),
              _KpiGrid(l10n: l10n),
              const SizedBox(height: AppSpacing.xl),
              _FoundationRow(financialYear: financialYear.label),
              const SizedBox(height: AppSpacing.xl),
              _RoadmapSection(l10n: l10n),
            ],
          ),
        ),
      ),
    );
  }
}

class _HeroPanel extends StatelessWidget {
  const _HeroPanel({required this.financialYear});

  final String financialYear;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return ClipRRect(
      borderRadius: AppRadii.card,
      child: Stack(
        children: <Widget>[
          Positioned.fill(
            child: DecoratedBox(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: <Color>[Color(0xFF202528), Color(0xFF101315)],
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
                    AppColors.orange.withValues(alpha: 0.22),
                    AppColors.orange.withValues(alpha: 0),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            right: 140,
            bottom: -150,
            child: Container(
              width: 300,
              height: 300,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.orange.withValues(alpha: 0.05),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.xxl),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final wide = constraints.maxWidth >= 900;
                final copy = Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        const BrandMark(size: 28),
                        const SizedBox(width: AppSpacing.sm),
                        Text(
                          l10n.dashboardHeroEyebrow.toUpperCase(),
                          style: AppTypography.style(
                            size: 10,
                            weight: FontWeight.w800,
                            color: AppColors.orange,
                            letterSpacing: 1.4,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 640),
                      child: Text(
                        l10n.dashboardHeroTitle,
                        style: AppTypography.style(
                          size: wide ? 34 : 25,
                          weight: FontWeight.w800,
                          color: AppColors.darkInk,
                          letterSpacing: wide ? -0.9 : -0.5,
                          height: 1.12,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 600),
                      child: Text(
                        l10n.dashboardHeroBody,
                        style: AppTypography.style(
                          size: 13.5,
                          weight: FontWeight.w500,
                          color: AppColors.darkInkMuted,
                          height: 1.55,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.sm,
                      children: <Widget>[
                        _UnitChip(
                          icon: Icons.scale_outlined,
                          label: l10n.dashboardUnitKg,
                        ),
                        _UnitChip(
                          icon: Icons.numbers_rounded,
                          label: l10n.dashboardUnitPieces,
                        ),
                        _UnitChip(
                          icon: Icons.shopping_bag_outlined,
                          label: l10n.dashboardUnitBags,
                        ),
                      ],
                    ),
                  ],
                );

                final summary = _HeroSummary(financialYear: financialYear);

                if (!wide) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      copy,
                      const SizedBox(height: AppSpacing.xl),
                      summary,
                    ],
                  );
                }

                return Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: <Widget>[
                    Expanded(child: copy),
                    const SizedBox(width: AppSpacing.xxl),
                    SizedBox(width: 260, child: summary),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _UnitChip extends StatelessWidget {
  const _UnitChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(AppRadii.pill),
        border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 14, color: AppColors.orange),
          const SizedBox(width: 6),
          Text(
            label,
            style: AppTypography.style(
              size: 11.5,
              weight: FontWeight.w700,
              color: AppColors.darkInk,
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroSummary extends StatelessWidget {
  const _HeroSummary({required this.financialYear});

  final String financialYear;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.24),
        borderRadius: BorderRadius.circular(AppRadii.md),
        border: Border.all(color: AppColors.darkLine),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            l10n.dashboardFinancialYear.toUpperCase(),
            style: AppTypography.style(
              size: 9,
              weight: FontWeight.w800,
              color: AppColors.darkInkMuted,
              letterSpacing: 1.1,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: <Widget>[
              const Icon(
                Icons.event_available_outlined,
                size: 17,
                color: AppColors.orange,
              ),
              const SizedBox(width: 7),
              Text(
                financialYear,
                style: AppTypography.style(
                  size: 20,
                  weight: FontWeight.w800,
                  color: AppColors.darkInk,
                  letterSpacing: -0.4,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Divider(color: AppColors.darkLine, height: 1),
          const SizedBox(height: AppSpacing.md),
          Text(
            l10n.dashboardDataState.toUpperCase(),
            style: AppTypography.style(
              size: 9,
              weight: FontWeight.w800,
              color: AppColors.darkInkMuted,
              letterSpacing: 1.1,
            ),
          ),
          const SizedBox(height: 7),
          Row(
            children: <Widget>[
              Container(
                width: 7,
                height: 7,
                decoration: const BoxDecoration(
                  color: AppColors.orange,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  l10n.dashboardNoActivity,
                  style: AppTypography.style(
                    size: 12,
                    weight: FontWeight.w600,
                    color: AppColors.darkInk,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _KpiGrid extends StatelessWidget {
  const _KpiGrid({required this.l10n});

  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final items = <_KpiData>[
      _KpiData(Icons.receipt_long_outlined, l10n.dashboardKpiTodaySales),
      _KpiData(Icons.shopping_cart_outlined, l10n.dashboardKpiMonthPurchases),
      _KpiData(Icons.inventory_2_outlined, l10n.dashboardKpiStockValue),
      _KpiData(Icons.call_received_rounded, l10n.dashboardKpiReceivables),
      _KpiData(Icons.call_made_rounded, l10n.dashboardKpiPayables),
      _KpiData(Icons.account_balance_outlined, l10n.dashboardKpiCashBank),
    ];

    return ResponsiveGrid(
      compactColumns: 1,
      mediumColumns: 2,
      expandedColumns: 3,
      children: <Widget>[
        for (final item in items) _KpiCard(icon: item.icon, label: item.label),
      ],
    );
  }
}

final class _KpiData {
  const _KpiData(this.icon, this.label);

  final IconData icon;
  final String label;
}

class _KpiCard extends StatelessWidget {
  const _KpiCard({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: theme.colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(AppRadii.md),
                ),
                child: Icon(icon, size: 19, color: theme.colorScheme.primary),
              ),
              const Spacer(),
              Icon(
                Icons.more_horiz_rounded,
                size: 18,
                color: theme.colorScheme.onSurfaceVariant.withValues(
                  alpha: 0.4,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            '—',
            style: AppTypography.style(
              size: 30,
              weight: FontWeight.w800,
              color: theme.colorScheme.onSurface.withValues(alpha: 0.55),
              height: 1.15,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: <Widget>[
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  color: theme.colorScheme.outline,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                l10n.dashboardNoActivity,
                style: AppTypography.style(
                  size: 10.5,
                  weight: FontWeight.w600,
                  color: theme.colorScheme.onSurfaceVariant.withValues(
                    alpha: 0.85,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FoundationRow extends StatelessWidget {
  const _FoundationRow({required this.financialYear});

  final String financialYear;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 1040;
        final checklist = const _ChecklistCard();
        final workspace = _WorkspaceCard(financialYear: financialYear);

        if (!wide) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              checklist,
              const SizedBox(height: AppSpacing.xl),
              workspace,
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Expanded(flex: 2, child: checklist),
            const SizedBox(width: AppSpacing.xl),
            Expanded(child: workspace),
          ],
        );
      },
    );
  }
}

class _ChecklistCard extends StatelessWidget {
  const _ChecklistCard();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final items = <String>[
      l10n.dashboardChecklistOne,
      l10n.dashboardChecklistTwo,
      l10n.dashboardChecklistThree,
      l10n.dashboardChecklistFour,
      l10n.dashboardChecklistFive,
    ];

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SectionHeader(
            title: l10n.dashboardChecklistTitle,
            subtitle: l10n.dashboardChecklistSubtitle,
            trailing: AppBadge(
              label: l10n.checklistProgress(items.length, items.length),
              tone: AppBadgeTone.success,
              icon: Icons.check_rounded,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadii.pill),
            child: LinearProgressIndicator(
              value: 1,
              minHeight: 4,
              backgroundColor: theme.colorScheme.surfaceContainerHigh,
              valueColor: AlwaysStoppedAnimation<Color>(
                theme.colorScheme.primary,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          for (var index = 0; index < items.length; index++) ...<Widget>[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 9),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Container(
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primaryContainer,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.check_rounded,
                      size: 14,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Text(
                      items[index],
                      style: theme.textTheme.bodyMedium,
                    ),
                  ),
                ],
              ),
            ),
            if (index != items.length - 1)
              Divider(color: theme.colorScheme.outlineVariant, height: 1),
          ],
        ],
      ),
    );
  }
}

class _WorkspaceCard extends StatelessWidget {
  const _WorkspaceCard({required this.financialYear});

  final String financialYear;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SectionHeader(
            title: l10n.dashboardWorkspaceTitle,
            trailing: AppBadge(
              label: l10n.shellLocalWorkspace,
              tone: AppBadgeTone.neutral,
              icon: Icons.wifi_off_rounded,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          _WorkspaceRow(
            icon: Icons.event_available_outlined,
            label: l10n.dashboardFinancialYear,
            value: financialYear,
          ),
          _WorkspaceRow(
            icon: Icons.desktop_windows_outlined,
            label: l10n.dashboardWorkspacePlatform,
            value: AppConfig.platformLabel,
          ),
          _WorkspaceRow(
            icon: Icons.storage_rounded,
            label: l10n.dashboardWorkspaceStorage,
            value: l10n.dashboardWorkspaceStorageValue,
          ),
          _WorkspaceRow(
            icon: Icons.inventory_2_outlined,
            label: l10n.dashboardWorkspaceData,
            value: l10n.dashboardWorkspaceDataValue,
          ),
          _WorkspaceRow(
            icon: Icons.cloud_off_rounded,
            label: l10n.dashboardWorkspaceSync,
            value: l10n.dashboardWorkspaceSyncValue,
          ),
        ],
      ),
    );
  }
}

class _WorkspaceRow extends StatelessWidget {
  const _WorkspaceRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: <Widget>[
          Icon(icon, size: 16, color: theme.colorScheme.onSurfaceVariant),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: theme.textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RoadmapSection extends StatelessWidget {
  const _RoadmapSection({required this.l10n});

  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final phases = <_RoadmapData>[
      _RoadmapData(
        phase: 3,
        title: l10n.dashboardRoadmapPhase3Title,
        body: l10n.dashboardRoadmapPhase3Body,
        icon: Icons.admin_panel_settings_outlined,
      ),
      _RoadmapData(
        phase: 4,
        title: l10n.dashboardRoadmapPhase4Title,
        body: l10n.dashboardRoadmapPhase4Body,
        icon: Icons.business_outlined,
      ),
      _RoadmapData(
        phase: 5,
        title: l10n.dashboardRoadmapPhase5Title,
        body: l10n.dashboardRoadmapPhase5Body,
        icon: Icons.receipt_long_outlined,
      ),
      _RoadmapData(
        phase: 6,
        title: l10n.dashboardRoadmapPhase6Title,
        body: l10n.dashboardRoadmapPhase6Body,
        icon: Icons.inventory_2_outlined,
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        SectionHeader(
          title: l10n.dashboardRoadmapTitle,
          subtitle: l10n.dashboardRoadmapSubtitle,
        ),
        const SizedBox(height: AppSpacing.lg),
        ResponsiveGrid(
          compactColumns: 1,
          mediumColumns: 2,
          expandedColumns: 4,
          children: <Widget>[
            for (final phase in phases)
              _RoadmapCard(
                phase: phase.phase,
                title: phase.title,
                body: phase.body,
                icon: phase.icon,
              ),
          ],
        ),
      ],
    );
  }
}

final class _RoadmapData {
  const _RoadmapData({
    required this.phase,
    required this.title,
    required this.body,
    required this.icon,
  });

  final int phase;
  final String title;
  final String body;
  final IconData icon;
}

class _RoadmapCard extends StatelessWidget {
  const _RoadmapCard({
    required this.phase,
    required this.title,
    required this.body,
    required this.icon,
  });

  final int phase;
  final String title;
  final String body;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      showShadow: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(AppRadii.sm),
                  border: Border.all(color: theme.colorScheme.outlineVariant),
                ),
                child: Icon(
                  icon,
                  size: 17,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const Spacer(),
              AppBadge(label: l10n.phase(phase), tone: AppBadgeTone.neutral),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(title, style: theme.textTheme.titleSmall),
          const SizedBox(height: AppSpacing.xs),
          Text(
            body,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: <Widget>[
              Icon(
                Icons.lock_outline_rounded,
                size: 13,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 5),
              Text(
                l10n.commonPlanned,
                style: AppTypography.style(
                  size: 10.5,
                  weight: FontWeight.w700,
                  color: theme.colorScheme.onSurfaceVariant,
                  letterSpacing: 0.2,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
