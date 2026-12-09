import 'package:erp_ui/erp_ui.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/app_router.dart';
import '../../../localization/app_localizations.dart';
import '../data/module_catalogue.dart';
import '../domain/erp_module.dart';
import 'module_icons.dart';

enum _ModuleFilter { all, available, planned }

class ModuleCataloguePage extends StatefulWidget {
  const ModuleCataloguePage({super.key});

  @override
  State<ModuleCataloguePage> createState() => _ModuleCataloguePageState();
}

class _ModuleCataloguePageState extends State<ModuleCataloguePage> {
  final TextEditingController _searchController = TextEditingController();
  _ModuleFilter _filter = _ModuleFilter.all;
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final modules = _visibleModules();

    return SingleChildScrollView(
      key: const Key('modules-page'),
      padding: context.pagePadding,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1440),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              PageHeader(
                eyebrow: l10n.modulesEyebrow,
                title: l10n.modulesTitle,
                subtitle: l10n.modulesSubtitle,
              ),
              const SizedBox(height: AppSpacing.xl),
              AppCard(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    TextField(
                      key: const Key('module-search'),
                      controller: _searchController,
                      onChanged: (value) => setState(() => _query = value),
                      decoration: InputDecoration(
                        hintText: l10n.modulesSearchHint,
                        prefixIcon: const Icon(Icons.search_rounded, size: 20),
                        suffixIcon: _query.isEmpty
                            ? null
                            : IconButton(
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() => _query = '');
                                },
                                icon: const Icon(Icons.close_rounded, size: 18),
                                tooltip: l10n.commonClose,
                              ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.sm,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: <Widget>[
                        _FilterChip(
                          key: const Key('filter-all'),
                          label: l10n.modulesFilterAll,
                          selected: _filter == _ModuleFilter.all,
                          onTap: () =>
                              setState(() => _filter = _ModuleFilter.all),
                        ),
                        _FilterChip(
                          key: const Key('filter-available'),
                          label: l10n.modulesFilterAvailable,
                          selected: _filter == _ModuleFilter.available,
                          onTap: () =>
                              setState(() => _filter = _ModuleFilter.available),
                        ),
                        _FilterChip(
                          key: const Key('filter-planned'),
                          label: l10n.modulesFilterPlanned,
                          selected: _filter == _ModuleFilter.planned,
                          onTap: () =>
                              setState(() => _filter = _ModuleFilter.planned),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Text(
                          l10n.moduleCount(
                            modules.length,
                            moduleCatalogue.length,
                          ),
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                color: Theme.of(
                                  context,
                                ).colorScheme.onSurfaceVariant,
                              ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Icon(
                          Icons.info_outline_rounded,
                          size: 15,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                        const SizedBox(width: 7),
                        Expanded(
                          child: Text(
                            l10n.modulesNote,
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.onSurfaceVariant,
                                ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              if (modules.isEmpty)
                AppCard(
                  child: EmptyState(
                    icon: Icons.search_off_rounded,
                    title: l10n.modulesEmptyTitle,
                    message: l10n.modulesEmptyBody,
                  ),
                )
              else
                ResponsiveGrid(
                  compactColumns: 1,
                  mediumColumns: 2,
                  expandedColumns: 3,
                  children: <Widget>[
                    for (final module in modules)
                      _ModuleCard(
                        key: ValueKey<String>('module-card-${module.id}'),
                        module: module,
                      ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }

  List<ErpModule> _visibleModules() {
    final query = _query.trim().toLowerCase();
    return moduleCatalogue
        .where((module) {
          final matchesFilter = switch (_filter) {
            _ModuleFilter.all => true,
            _ModuleFilter.available => module.isAvailable,
            _ModuleFilter.planned => !module.isAvailable,
          };
          if (!matchesFilter) {
            return false;
          }
          if (query.isEmpty) {
            return true;
          }
          final l10n = AppLocalizations.of(context);
          return module.id.toLowerCase().contains(query) ||
              l10n.moduleName(module.id).toLowerCase().contains(query) ||
              l10n.moduleDescription(module.id).toLowerCase().contains(query);
        })
        .toList(growable: false);
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadii.pill),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: selected
                ? theme.colorScheme.primaryContainer
                : theme.colorScheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(AppRadii.pill),
            border: Border.all(
              color: selected
                  ? theme.colorScheme.primary.withValues(alpha: 0.45)
                  : theme.colorScheme.outlineVariant,
            ),
          ),
          child: Text(
            label,
            style: AppTypography.style(
              size: 12,
              weight: FontWeight.w700,
              color: selected
                  ? theme.colorScheme.primary
                  : theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }
}

class _ModuleCard extends StatelessWidget {
  const _ModuleCard({super.key, required this.module});

  final ErpModule module;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final available = module.isAvailable;

    return SizedBox(
      height: 232,
      child: AppCard(
        onTap: () => context.go(
          AppRoutes.routeForModule(module.id) ??
              AppRoutes.moduleDetail(module.id),
        ),
        borderColor: available
            ? theme.colorScheme.primary.withValues(alpha: 0.5)
            : null,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: available
                        ? theme.colorScheme.primaryContainer
                        : theme.colorScheme.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(AppRadii.md),
                    border: Border.all(
                      color: available
                          ? theme.colorScheme.primary.withValues(alpha: 0.35)
                          : theme.colorScheme.outlineVariant,
                    ),
                  ),
                  child: Icon(
                    iconForModule(module.id),
                    size: 20,
                    color: available
                        ? theme.colorScheme.primary
                        : theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const Spacer(),
                AppBadge(
                  label: available
                      ? l10n.commonAvailable
                      : l10n.phase(module.phase),
                  tone: available ? AppBadgeTone.orange : AppBadgeTone.neutral,
                  icon: available ? Icons.check_rounded : null,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              l10n.moduleName(module.id),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: AppSpacing.xs),
            Expanded(
              child: Text(
                l10n.moduleDescription(module.id),
                maxLines: 4,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: <Widget>[
                Icon(
                  available
                      ? Icons.arrow_forward_rounded
                      : Icons.lock_outline_rounded,
                  size: 14,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 6),
                Text(
                  available
                      ? l10n.moduleDetailAvailableNow
                      : l10n.plannedForPhase(module.phase),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.style(
                    size: 10.5,
                    weight: FontWeight.w700,
                    color: theme.colorScheme.primary,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
