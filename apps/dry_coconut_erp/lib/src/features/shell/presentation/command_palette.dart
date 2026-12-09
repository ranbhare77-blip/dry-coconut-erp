import 'package:erp_ui/erp_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/app_router.dart';
import '../../../localization/app_localizations.dart';
import '../../modules/data/module_catalogue.dart';
import '../../modules/presentation/module_icons.dart';
import '../../settings/application/settings_controller.dart';
import '../../settings/domain/app_settings.dart';

/// A command palette result that the shell executes after the dialog closes.
sealed class CommandResult {
  const CommandResult();
}

final class NavigateCommand extends CommandResult {
  const NavigateCommand(this.path);

  final String path;
}

final class SetThemeCommand extends CommandResult {
  const SetThemeCommand(this.mode);

  final ThemeMode mode;
}

final class SetLanguageCommand extends CommandResult {
  const SetLanguageCommand(this.language);

  final AppLanguage language;
}

Future<CommandResult?> showCommandPalette(BuildContext context) {
  return showDialog<CommandResult>(
    context: context,
    barrierColor: Colors.black.withValues(alpha: 0.42),
    builder: (context) => const _CommandPaletteDialog(),
  );
}

enum _PaletteSection { pages, modules, actions }

final class _PaletteEntry {
  const _PaletteEntry({
    required this.id,
    required this.label,
    required this.section,
    required this.icon,
    required this.result,
    this.subtitle,
  });

  final String id;
  final String label;
  final String? subtitle;
  final _PaletteSection section;
  final IconData icon;
  final CommandResult result;
}

class _CommandPaletteDialog extends ConsumerStatefulWidget {
  const _CommandPaletteDialog();

  @override
  ConsumerState<_CommandPaletteDialog> createState() =>
      _CommandPaletteDialogState();
}

class _CommandPaletteDialogState extends ConsumerState<_CommandPaletteDialog> {
  final TextEditingController _controller = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final entries = _entries(l10n);
    final normalized = _query.trim().toLowerCase();
    final results = normalized.isEmpty
        ? entries
        : entries
              .where(
                (entry) =>
                    entry.label.toLowerCase().contains(normalized) ||
                    (entry.subtitle?.toLowerCase().contains(normalized) ??
                        false),
              )
              .toList(growable: false);

    return Dialog(
      backgroundColor: theme.colorScheme.surface,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 40),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.lg),
        side: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640, maxHeight: 560),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: TextField(
                key: const Key('command-palette-input'),
                controller: _controller,
                autofocus: true,
                textInputAction: TextInputAction.search,
                onChanged: (value) => setState(() => _query = value),
                onSubmitted: (_) => _submitFirst(results),
                decoration: InputDecoration(
                  hintText: l10n.paletteHint,
                  prefixIcon: const Icon(Icons.search_rounded, size: 20),
                  suffixIcon: _query.isEmpty
                      ? null
                      : IconButton(
                          onPressed: () {
                            _controller.clear();
                            setState(() => _query = '');
                          },
                          icon: const Icon(Icons.close_rounded, size: 18),
                          tooltip: l10n.commonClose,
                        ),
                ),
              ),
            ),
            Divider(height: 1, color: theme.colorScheme.outlineVariant),
            Flexible(
              child: results.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.all(AppSpacing.xxl),
                      child: Text(
                        l10n.paletteNoResults,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    )
                  : ListView(
                      shrinkWrap: true,
                      padding: const EdgeInsets.symmetric(
                        vertical: AppSpacing.sm,
                      ),
                      children: _buildGroupedResults(results, l10n, theme),
                    ),
            ),
            Divider(height: 1, color: theme.colorScheme.outlineVariant),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.md,
              ),
              child: Row(
                children: <Widget>[
                  Icon(
                    Icons.keyboard_return_rounded,
                    size: 15,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    l10n.paletteFooter,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildGroupedResults(
    List<_PaletteEntry> results,
    AppLocalizations l10n,
    ThemeData theme,
  ) {
    final widgets = <Widget>[];
    for (final section in _PaletteSection.values) {
      final sectionEntries = results
          .where((entry) => entry.section == section)
          .toList();
      if (sectionEntries.isEmpty) {
        continue;
      }
      widgets.add(
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            AppSpacing.xs,
          ),
          child: Text(
            switch (section) {
              _PaletteSection.pages => l10n.palettePages,
              _PaletteSection.modules => l10n.paletteModules,
              _PaletteSection.actions => l10n.paletteActions,
            },
            style: AppTypography.style(
              size: 10.5,
              weight: FontWeight.w800,
              color: theme.colorScheme.onSurfaceVariant,
              letterSpacing: 1,
            ),
          ),
        ),
      );
      for (final entry in sectionEntries) {
        widgets.add(
          InkWell(
            key: ValueKey<String>('palette-${entry.id}'),
            onTap: () => Navigator.of(context).pop(entry.result),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: 11,
              ),
              child: Row(
                children: <Widget>[
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(AppRadii.sm),
                      border: Border.all(
                        color: theme.colorScheme.outlineVariant,
                      ),
                    ),
                    child: Icon(
                      entry.icon,
                      size: 18,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(entry.label, style: theme.textTheme.titleSmall),
                        if (entry.subtitle != null)
                          Text(
                            entry.subtitle!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.arrow_forward_rounded,
                    size: 16,
                    color: theme.colorScheme.onSurfaceVariant.withValues(
                      alpha: 0.7,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }
    }
    return widgets;
  }

  void _submitFirst(List<_PaletteEntry> results) {
    if (results.isEmpty) {
      return;
    }
    Navigator.of(context).pop(results.first.result);
  }

  List<_PaletteEntry> _entries(AppLocalizations l10n) {
    final language = ref.watch(
      settingsControllerProvider.select((settings) => settings.language),
    );
    final targetLanguage = language == AppLanguage.english
        ? AppLanguage.marathi
        : AppLanguage.english;
    final targetLanguageLabel = targetLanguage == AppLanguage.english
        ? l10n.settingsLanguageEnglish
        : l10n.settingsLanguageMarathi;
    final targetTheme = Theme.of(context).brightness == Brightness.dark
        ? ThemeMode.light
        : ThemeMode.dark;

    return <_PaletteEntry>[
      _PaletteEntry(
        id: 'page-dashboard',
        label: l10n.navDashboard,
        section: _PaletteSection.pages,
        icon: Icons.space_dashboard_outlined,
        result: const NavigateCommand(AppRoutes.dashboard),
      ),
      _PaletteEntry(
        id: 'page-modules',
        label: l10n.navModules,
        section: _PaletteSection.pages,
        icon: Icons.grid_view_rounded,
        result: const NavigateCommand(AppRoutes.modules),
      ),
      _PaletteEntry(
        id: 'page-settings',
        label: l10n.navSettings,
        section: _PaletteSection.pages,
        icon: Icons.tune_rounded,
        result: const NavigateCommand(AppRoutes.settings),
      ),
      for (final module in moduleCatalogue)
        _PaletteEntry(
          id: 'module-${module.id}',
          label: l10n.moduleName(module.id),
          subtitle: module.isAvailable
              ? l10n.commonAvailable
              : l10n.phase(module.phase),
          section: _PaletteSection.modules,
          icon: iconForModule(module.id),
          result: NavigateCommand(
            module.isAvailable
                ? (AppRoutes.routeForModule(module.id) ??
                      AppRoutes.moduleDetail(module.id))
                : AppRoutes.moduleDetail(module.id),
          ),
        ),
      _PaletteEntry(
        id: 'action-theme',
        label: l10n.paletteToggleTheme,
        section: _PaletteSection.actions,
        icon: Icons.brightness_6_rounded,
        result: SetThemeCommand(targetTheme),
      ),
      _PaletteEntry(
        id: 'action-language',
        label: l10n.paletteSwitchLanguage(targetLanguageLabel),
        section: _PaletteSection.actions,
        icon: Icons.translate_rounded,
        result: SetLanguageCommand(targetLanguage),
      ),
    ];
  }
}
