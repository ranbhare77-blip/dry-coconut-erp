import 'package:erp_ui/erp_ui.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/app_router.dart';
import '../../../localization/app_localizations.dart';
import '../data/module_catalogue.dart';
import '../domain/erp_module.dart';
import 'module_icons.dart';

class ModuleDetailPage extends StatelessWidget {
  const ModuleDetailPage({super.key, required this.moduleId});

  final String moduleId;

  @override
  Widget build(BuildContext context) {
    final module = findModuleById(moduleId);
    if (module == null) {
      return _MissingModule(moduleId: moduleId);
    }
    return _ModuleDetail(module: module);
  }
}

class _ModuleDetail extends StatelessWidget {
  const _ModuleDetail({required this.module});

  final ErpModule module;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final available = module.isAvailable;
    final moduleRoute = AppRoutes.routeForModule(module.id);

    return SingleChildScrollView(
      key: const Key('module-detail-page'),
      padding: context.pagePadding,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1120),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              PageHeader(
                eyebrow: l10n.moduleDetailEyebrow,
                title: l10n.moduleName(module.id),
                subtitle: l10n.moduleDescription(module.id),
                actions: <Widget>[
                  OutlinedButton.icon(
                    onPressed: () => context.go(AppRoutes.modules),
                    icon: const Icon(Icons.arrow_back_rounded, size: 18),
                    label: Text(l10n.moduleDetailBackToCatalogue),
                  ),
                  if (available && moduleRoute != null)
                    FilledButton.icon(
                      key: const Key('module-open'),
                      onPressed: () => context.go(moduleRoute),
                      icon: const Icon(Icons.open_in_new_rounded, size: 18),
                      label: Text(l10n.t('Open module', 'मॉड्यूल उघडा')),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.xl),
              AppCard(
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Container(
                      width: 58,
                      height: 58,
                      decoration: BoxDecoration(
                        color: available
                            ? theme.colorScheme.primaryContainer
                            : theme.colorScheme.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(AppRadii.lg),
                        border: Border.all(
                          color: available
                              ? theme.colorScheme.primary.withValues(alpha: 0.4)
                              : theme.colorScheme.outlineVariant,
                        ),
                      ),
                      child: Icon(
                        iconForModule(module.id),
                        size: 27,
                        color: available
                            ? theme.colorScheme.primary
                            : theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.lg),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Wrap(
                            spacing: AppSpacing.sm,
                            runSpacing: AppSpacing.sm,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: <Widget>[
                              Text(
                                l10n.moduleName(module.id),
                                style: theme.textTheme.headlineSmall,
                              ),
                              AppBadge(
                                label: available
                                    ? l10n.moduleDetailAvailableNow
                                    : l10n.commonPlanned,
                                tone: available
                                    ? AppBadgeTone.success
                                    : AppBadgeTone.neutral,
                                icon: available
                                    ? Icons.check_rounded
                                    : Icons.lock_outline_rounded,
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Text(
                            l10n.moduleDescription(module.id),
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          Wrap(
                            spacing: AppSpacing.sm,
                            runSpacing: AppSpacing.sm,
                            children: <Widget>[
                              _MetaChip(
                                label: l10n.moduleDetailPhaseLabel,
                                value: l10n.phase(module.phase),
                              ),
                              _MetaChip(
                                label: l10n.moduleDetailIdLabel,
                                value: module.id,
                                monospace: true,
                              ),
                              _MetaChip(
                                label: l10n.moduleDetailStatusLabel,
                                value: available
                                    ? l10n.commonAvailable
                                    : l10n.commonPlanned,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              ResponsiveGrid(
                compactColumns: 1,
                mediumColumns: 1,
                expandedColumns: 2,
                children: <Widget>[
                  _PhasePlanCard(module: module),
                  const _DeliveryCard(),
                ],
              ),
              const SizedBox(height: AppSpacing.xl),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () => context.go(AppRoutes.modules),
                  icon: const Icon(Icons.grid_view_rounded, size: 17),
                  label: Text(l10n.moduleDetailBackToCatalogue),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MetaChip extends StatelessWidget {
  const _MetaChip({
    required this.label,
    required this.value,
    this.monospace = false,
  });

  final String label;
  final String value;
  final bool monospace;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppRadii.sm),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            '$label: ',
            style: AppTypography.style(
              size: 10.5,
              weight: FontWeight.w600,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          Text(
            value,
            style: AppTypography.style(
              size: 10.5,
              weight: FontWeight.w800,
              color: theme.colorScheme.onSurface,
              letterSpacing: monospace ? 0.3 : 0,
            ),
          ),
        ],
      ),
    );
  }
}

class _PhasePlanCard extends StatelessWidget {
  const _PhasePlanCard({required this.module});

  final ErpModule module;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final available = module.isAvailable;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SectionHeader(
            title: l10n.moduleDetailPhaseLabel,
            trailing: AppBadge(
              label: l10n.phase(module.phase),
              tone: available ? AppBadgeTone.orange : AppBadgeTone.neutral,
              icon: available ? Icons.bolt_rounded : Icons.lock_outline_rounded,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            available
                ? l10n.moduleDetailAvailableNote
                : l10n.moduleDetailPhaseNote(module.phase),
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              height: 1.6,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(AppRadii.sm),
              border: Border.all(color: theme.colorScheme.outlineVariant),
            ),
            child: Row(
              children: <Widget>[
                Icon(
                  available
                      ? Icons.check_circle_outline_rounded
                      : Icons.engineering_outlined,
                  size: 18,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    available ? l10n.commonAvailable : l10n.commonPlanned,
                    style: theme.textTheme.titleSmall,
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

class _DeliveryCard extends StatelessWidget {
  const _DeliveryCard();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final items = <String>[
      l10n.moduleDetailDeliveryMigrations,
      l10n.moduleDetailDeliveryTests,
      l10n.moduleDetailDeliveryPermissions,
      l10n.moduleDetailDeliveryBilingual,
    ];

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SectionHeader(title: l10n.moduleDetailDeliveryTitle),
          const SizedBox(height: AppSpacing.lg),
          for (var index = 0; index < items.length; index++) ...<Widget>[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 9),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Icon(
                    Icons.check_circle_outline_rounded,
                    size: 19,
                    color: theme.colorScheme.primary,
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

class _MissingModule extends StatelessWidget {
  const _MissingModule({required this.moduleId});

  final String moduleId;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: context.pagePadding,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: AppCard(
            child: EmptyState(
              icon: Icons.widgets_outlined,
              title: l10n.moduleDetailNotFoundTitle,
              message: '${l10n.moduleDetailNotFoundBody}\n$moduleId',
              action: FilledButton.icon(
                onPressed: () => context.go(AppRoutes.modules),
                icon: const Icon(Icons.grid_view_rounded, size: 18),
                label: Text(l10n.moduleDetailBackToCatalogue),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
