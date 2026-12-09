import 'package:erp_core/erp_core.dart';
import 'package:erp_ui/erp_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/app_router.dart';
import '../../../core/config/app_config.dart';
import '../../../localization/app_localizations.dart';
import '../../../localization/labels.dart';
import '../../auth/application/session_controller.dart';
import '../../settings/application/settings_actions.dart';
import '../../settings/application/settings_controller.dart';
import '../../settings/domain/app_settings.dart';
import 'command_palette.dart';
import 'navigation.dart';

class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key, required this.location, required this.child});

  final String location;
  final Widget child;

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  Future<void> _openCommandPalette() async {
    final result = await showCommandPalette(context);
    if (!mounted || result == null) {
      return;
    }
    switch (result) {
      case NavigateCommand(:final path):
        context.go(path);
      case SetThemeCommand(:final mode):
        await applyThemeMode(context, ref, mode);
      case SetLanguageCommand(:final language):
        await applyLanguage(context, ref, language);
    }
  }

  Future<void> _toggleTheme() async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    await applyThemeMode(
      context,
      ref,
      isDark ? ThemeMode.light : ThemeMode.dark,
    );
  }

  @override
  Widget build(BuildContext context) {
    final windowClass = AppBreakpoints.of(context);
    final isCompact = windowClass == WindowClass.compact;
    final destination = destinationForLocation(widget.location);
    final currentLanguage = ref.watch(
      settingsControllerProvider.select((settings) => settings.language),
    );

    return Shortcuts(
      shortcuts: const <ShortcutActivator, Intent>{
        SingleActivator(LogicalKeyboardKey.keyK, control: true):
            _OpenCommandPaletteIntent(),
        SingleActivator(LogicalKeyboardKey.keyK, meta: true):
            _OpenCommandPaletteIntent(),
      },
      child: Actions(
        actions: <Type, Action<Intent>>{
          _OpenCommandPaletteIntent: CallbackAction<_OpenCommandPaletteIntent>(
            onInvoke: (intent) {
              _openCommandPalette();
              return null;
            },
          ),
        },
        child: Focus(
          autofocus: true,
          child: Scaffold(
            body: SafeArea(
              child: isCompact
                  ? _MobileBody(
                      location: widget.location,
                      destination: destination,
                      onOpenPalette: _openCommandPalette,
                      onToggleTheme: _toggleTheme,
                      onLanguageSelected: (language) =>
                          applyLanguage(context, ref, language),
                      currentLanguage: currentLanguage,
                      child: widget.child,
                    )
                  : _DesktopBody(
                      location: widget.location,
                      destination: destination,
                      expanded: windowClass == WindowClass.expanded,
                      onOpenPalette: _openCommandPalette,
                      onToggleTheme: _toggleTheme,
                      onLanguageSelected: (language) =>
                          applyLanguage(context, ref, language),
                      currentLanguage: currentLanguage,
                      child: widget.child,
                    ),
            ),
            bottomNavigationBar: isCompact
                ? SafeArea(
                    top: false,
                    child: _MobileNavigation(location: widget.location),
                  )
                : null,
          ),
        ),
      ),
    );
  }
}

class _OpenCommandPaletteIntent extends Intent {
  const _OpenCommandPaletteIntent();
}

class _DesktopBody extends StatelessWidget {
  const _DesktopBody({
    required this.location,
    required this.destination,
    required this.expanded,
    required this.onOpenPalette,
    required this.onToggleTheme,
    required this.onLanguageSelected,
    required this.currentLanguage,
    required this.child,
  });

  final String location;
  final NavDestination? destination;
  final bool expanded;
  final VoidCallback onOpenPalette;
  final VoidCallback onToggleTheme;
  final ValueChanged<AppLanguage> onLanguageSelected;
  final AppLanguage currentLanguage;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: <Widget>[
        _SideNavigation(
          location: location,
          expanded: expanded,
          destination: destination,
        ),
        Expanded(
          child: ColoredBox(
            color: theme.scaffoldBackgroundColor,
            child: Column(
              children: <Widget>[
                _TopBar(
                  showPhaseBadge: expanded,
                  destination: destination,
                  onOpenPalette: onOpenPalette,
                  onToggleTheme: onToggleTheme,
                  onLanguageSelected: onLanguageSelected,
                  currentLanguage: currentLanguage,
                ),
                Expanded(child: child),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _MobileBody extends StatelessWidget {
  const _MobileBody({
    required this.location,
    required this.destination,
    required this.onOpenPalette,
    required this.onToggleTheme,
    required this.onLanguageSelected,
    required this.currentLanguage,
    required this.child,
  });

  final String location;
  final NavDestination? destination;
  final VoidCallback onOpenPalette;
  final VoidCallback onToggleTheme;
  final ValueChanged<AppLanguage> onLanguageSelected;
  final AppLanguage currentLanguage;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final title = _titleFor(l10n, location, destination);

    return Column(
      children: <Widget>[
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            border: Border(
              bottom: BorderSide(color: theme.colorScheme.outlineVariant),
            ),
          ),
          child: Row(
            children: <Widget>[
              const BrandMark(size: 32),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      l10n.appName.toUpperCase(),
                      style: AppTypography.style(
                        size: 9.5,
                        weight: FontWeight.w800,
                        color: theme.colorScheme.primary,
                        letterSpacing: 1.1,
                        height: 1.1,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall,
                    ),
                  ],
                ),
              ),
              _IconAction(
                key: const Key('command-trigger'),
                icon: Icons.search_rounded,
                tooltip: l10n.shellSearchTooltip,
                onPressed: onOpenPalette,
              ),
              _LanguageButton(
                currentLanguage: currentLanguage,
                onSelected: onLanguageSelected,
                compact: true,
              ),
              _IconAction(
                key: const Key('theme-toggle'),
                icon: theme.brightness == Brightness.dark
                    ? Icons.light_mode_outlined
                    : Icons.dark_mode_outlined,
                tooltip: theme.brightness == Brightness.dark
                    ? l10n.shellSwitchToLight
                    : l10n.shellSwitchToDark,
                onPressed: onToggleTheme,
              ),
            ],
          ),
        ),
        Expanded(child: child),
      ],
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.showPhaseBadge,
    required this.destination,
    required this.onOpenPalette,
    required this.onToggleTheme,
    required this.onLanguageSelected,
    required this.currentLanguage,
  });

  final bool showPhaseBadge;
  final NavDestination? destination;
  final VoidCallback onOpenPalette;
  final VoidCallback onToggleTheme;
  final ValueChanged<AppLanguage> onLanguageSelected;
  final AppLanguage currentLanguage;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);

    return Container(
      height: 72,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border(
          bottom: BorderSide(color: theme.colorScheme.outlineVariant),
        ),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final showFullSearch = constraints.maxWidth >= 720;
          final currentLabel = destination?.label(l10n) ?? l10n.appName;
          return Row(
            children: <Widget>[
              if (showPhaseBadge) ...<Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        '${l10n.t('Workspace', 'कार्यक्षेत्र')} / $currentLabel',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.style(
                          size: 11,
                          weight: FontWeight.w600,
                          color: theme.colorScheme.onSurfaceVariant,
                          height: 1.2,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        currentLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.style(
                          size: 19,
                          weight: FontWeight.w800,
                          color: theme.colorScheme.onSurface,
                          height: 1.15,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
              ] else ...<Widget>[
                if (showFullSearch)
                  _CommandTrigger(onTap: onOpenPalette)
                else
                  _IconAction(
                    key: const Key('command-trigger'),
                    icon: Icons.search_rounded,
                    tooltip: l10n.shellSearchTooltip,
                    onPressed: onOpenPalette,
                  ),
                const Spacer(),
              ],
              if (showPhaseBadge) ...<Widget>[
                if (showFullSearch)
                  _CommandTrigger(onTap: onOpenPalette)
                else
                  _IconAction(
                    key: const Key('command-trigger'),
                    icon: Icons.search_rounded,
                    tooltip: l10n.shellSearchTooltip,
                    onPressed: onOpenPalette,
                  ),
                const SizedBox(width: AppSpacing.md),
              ],
              if (showPhaseBadge) ...<Widget>[
                AppBadge(
                  label: l10n.shellPhaseBadge,
                  tone: AppBadgeTone.orange,
                  icon: Icons.bolt_rounded,
                ),
                const SizedBox(width: AppSpacing.lg),
              ],
              const _UserMenu(),
              const SizedBox(width: AppSpacing.xs),
              _LanguageButton(
                currentLanguage: currentLanguage,
                onSelected: onLanguageSelected,
              ),
              const SizedBox(width: AppSpacing.xs),
              _IconAction(
                key: const Key('theme-toggle'),
                icon: theme.brightness == Brightness.dark
                    ? Icons.light_mode_outlined
                    : Icons.dark_mode_outlined,
                tooltip: theme.brightness == Brightness.dark
                    ? l10n.shellSwitchToLight
                    : l10n.shellSwitchToDark,
                onPressed: onToggleTheme,
              ),
            ],
          );
        },
      ),
    );
  }
}

class _CommandTrigger extends StatelessWidget {
  const _CommandTrigger({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);

    return SizedBox(
      width: 340,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: const Key('command-trigger'),
          onTap: onTap,
          borderRadius: AppRadii.control,
          child: Container(
            height: 42,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerLow,
              borderRadius: AppRadii.control,
              border: Border.all(color: theme.colorScheme.outlineVariant),
            ),
            child: Row(
              children: <Widget>[
                Icon(
                  Icons.search_rounded,
                  size: 18,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    l10n.shellSearchHint,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                _Keycap(label: 'Ctrl'),
                const SizedBox(width: 3),
                _Keycap(label: 'K'),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Keycap extends StatelessWidget {
  const _Keycap({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Text(
        label,
        style: AppTypography.style(
          size: 9.5,
          weight: FontWeight.w700,
          color: theme.colorScheme.onSurfaceVariant,
          height: 1.2,
        ),
      ),
    );
  }
}

class _IconAction extends StatelessWidget {
  const _IconAction({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: onPressed,
      tooltip: tooltip,
      icon: Icon(icon, size: 20),
      visualDensity: VisualDensity.compact,
      style: IconButton.styleFrom(
        foregroundColor: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    );
  }
}

class _LanguageButton extends StatelessWidget {
  const _LanguageButton({
    required this.currentLanguage,
    required this.onSelected,
    this.compact = false,
  });

  final AppLanguage currentLanguage;
  final ValueChanged<AppLanguage> onSelected;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final label = currentLanguage == AppLanguage.english ? 'EN' : 'मराठी';

    return PopupMenuButton<AppLanguage>(
      key: const Key('language-menu'),
      tooltip: l10n.shellLanguage,
      onSelected: onSelected,
      offset: const Offset(0, 42),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.md),
      ),
      itemBuilder: (context) => <PopupMenuEntry<AppLanguage>>[
        _languageItem(
          context,
          AppLanguage.english,
          l10n.settingsLanguageEnglish,
        ),
        _languageItem(
          context,
          AppLanguage.marathi,
          l10n.settingsLanguageMarathi,
        ),
      ],
      child: Container(
        height: 38,
        padding: EdgeInsets.symmetric(horizontal: compact ? 7 : 10),
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerLow,
          borderRadius: AppRadii.control,
          border: Border.all(color: theme.colorScheme.outlineVariant),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(
              Icons.language_rounded,
              size: 17,
              color: theme.colorScheme.onSurfaceVariant,
            ),
            if (!compact) ...<Widget>[
              const SizedBox(width: 6),
              Text(label, style: theme.textTheme.labelMedium),
            ],
          ],
        ),
      ),
    );
  }

  PopupMenuItem<AppLanguage> _languageItem(
    BuildContext context,
    AppLanguage language,
    String label,
  ) {
    final selected = language == currentLanguage;
    final theme = Theme.of(context);
    return PopupMenuItem<AppLanguage>(
      value: language,
      child: Row(
        children: <Widget>[
          Icon(
            selected ? Icons.check_rounded : Icons.translate_rounded,
            size: 17,
            color: selected
                ? theme.colorScheme.primary
                : theme.colorScheme.onSurfaceVariant,
          ),
          const SizedBox(width: AppSpacing.sm),
          Text(label),
        ],
      ),
    );
  }
}

class _UserMenu extends ConsumerWidget {
  const _UserMenu();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final user = ref.watch(sessionControllerProvider).valueOrNull?.currentUser;
    if (user == null) {
      return const SizedBox.shrink();
    }
    return PopupMenuButton<String>(
      key: const Key('user-menu'),
      tooltip: user.name,
      offset: const Offset(0, 42),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.md),
      ),
      onSelected: (value) async {
        switch (value) {
          case 'settings':
            context.go(AppRoutes.settings);
          case 'users':
            context.go(AppRoutes.users);
          case 'audit':
            context.go(AppRoutes.audit);
          case 'backup':
            context.go(AppRoutes.backup);
          case 'sign-out':
            await ref.read(sessionControllerProvider.notifier).signOut();
        }
      },
      itemBuilder: (context) => <PopupMenuEntry<String>>[
        PopupMenuItem<String>(
          enabled: false,
          child: Row(
            children: <Widget>[
              CircleAvatar(
                radius: 16,
                backgroundColor: theme.colorScheme.primaryContainer,
                child: Text(
                  user.initials,
                  style: AppTypography.style(
                    size: 11,
                    weight: FontWeight.w800,
                    color: theme.colorScheme.primary,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      user.name,
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    Text(
                      l10n.roleLabel(user.role),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const PopupMenuDivider(),
        if (user.can(AppPermission.manageUsers))
          PopupMenuItem<String>(
            value: 'users',
            child: _menuRow(
              context,
              Icons.people_alt_outlined,
              l10n.t('Users & roles', 'वापरकर्ते आणि भूमिका'),
            ),
          ),
        if (user.can(AppPermission.viewAuditLogs))
          PopupMenuItem<String>(
            value: 'audit',
            child: _menuRow(
              context,
              Icons.verified_outlined,
              l10n.t('Audit trail', 'ऑडिट नोंद'),
            ),
          ),
        if (user.can(AppPermission.manageBackups))
          PopupMenuItem<String>(
            value: 'backup',
            child: _menuRow(
              context,
              Icons.backup_outlined,
              l10n.t('Backup & restore', 'बॅकअप आणि पुनर्संचयित'),
            ),
          ),
        PopupMenuItem<String>(
          value: 'settings',
          child: _menuRow(context, Icons.tune_rounded, l10n.navSettings),
        ),
        const PopupMenuDivider(),
        PopupMenuItem<String>(
          value: 'sign-out',
          child: _menuRow(
            context,
            Icons.logout_rounded,
            l10n.t('Sign out', 'साइन आउट'),
          ),
        ),
      ],
      child: Container(
        height: 38,
        padding: const EdgeInsets.only(left: 4, right: 8),
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerLow,
          borderRadius: AppRadii.control,
          border: Border.all(color: theme.colorScheme.outlineVariant),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            CircleAvatar(
              radius: 14,
              backgroundColor: theme.colorScheme.primaryContainer,
              child: Text(
                user.initials,
                style: AppTypography.style(
                  size: 10.5,
                  weight: FontWeight.w800,
                  color: theme.colorScheme.primary,
                ),
              ),
            ),
            const SizedBox(width: 5),
            Icon(
              Icons.expand_more_rounded,
              size: 16,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }

  Widget _menuRow(BuildContext context, IconData icon, String label) {
    final theme = Theme.of(context);
    return Row(
      children: <Widget>[
        Icon(icon, size: 17, color: theme.colorScheme.onSurfaceVariant),
        const SizedBox(width: AppSpacing.sm),
        Text(label),
      ],
    );
  }
}

class _SideNavigation extends StatelessWidget {
  const _SideNavigation({
    required this.location,
    required this.expanded,
    required this.destination,
  });

  final String location;
  final bool expanded;
  final NavDestination? destination;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final width = expanded ? 248.0 : 84.0;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border(
          right: BorderSide(color: theme.colorScheme.outlineVariant),
        ),
      ),
      child: SizedBox(
        width: width,
        child: Column(
          children: <Widget>[
            Padding(
              padding: EdgeInsets.fromLTRB(
                expanded ? AppSpacing.md : 0,
                AppSpacing.lg,
                expanded ? AppSpacing.md : 0,
                AppSpacing.lg,
              ),
              child: expanded
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: ColoredBox(
                        color: Colors.white,
                        child: Padding(
                          padding: const EdgeInsets.all(6),
                          child: Image.asset(
                            'assets/images/anjana_traders_logo.png',
                            height: 78,
                            fit: BoxFit.contain,
                            errorBuilder: (context, error, stackTrace) =>
                                const AppLogo(markSize: 34),
                          ),
                        ),
                      ),
                    )
                  : const Center(child: BrandMark(size: 38)),
            ),
            Divider(height: 1, color: theme.colorScheme.outlineVariant),
            Expanded(
              child: ListView(
                padding: EdgeInsets.symmetric(
                  horizontal: expanded ? AppSpacing.md : AppSpacing.md,
                  vertical: AppSpacing.lg,
                ),
                children: <Widget>[
                  if (expanded) _SideSectionLabel(l10n.navGroupWorkspace),
                  _SideNavTile(
                    destination: NavDestination.dashboard,
                    selected: destination == NavDestination.dashboard,
                    expanded: expanded,
                  ),
                  _SideNavTile(
                    destination: NavDestination.modules,
                    selected: destination == NavDestination.modules,
                    expanded: expanded,
                  ),
                  if (expanded)
                    _SideSectionLabel(l10n.navGroupOperations)
                  else
                    const _RailDivider(),
                  for (final item in NavDestination.operations)
                    _SideNavTile(
                      destination: item,
                      selected: destination == item,
                      expanded: expanded,
                    ),
                  if (expanded)
                    _SideSectionLabel(l10n.navGroupFinance)
                  else
                    const _RailDivider(),
                  for (final item in NavDestination.finance)
                    _SideNavTile(
                      destination: item,
                      selected: destination == item,
                      expanded: expanded,
                    ),
                  if (expanded)
                    const SizedBox(height: AppSpacing.md)
                  else
                    const _RailDivider(),
                  _SideNavTile(
                    destination: NavDestination.settings,
                    selected: destination == NavDestination.settings,
                    expanded: expanded,
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: theme.colorScheme.outlineVariant),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: expanded
                  ? const _LocalWorkspaceCard()
                  : Tooltip(
                      message: l10n.shellLocalWorkspace,
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.sm),
                        child: Icon(
                          Icons.wifi_off_rounded,
                          size: 19,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SideSectionLabel extends StatelessWidget {
  const _SideSectionLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.sm,
      ),
      child: Text(
        label.toUpperCase(),
        style: AppTypography.style(
          size: 10,
          weight: FontWeight.w800,
          color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.75),
          letterSpacing: 1.3,
          height: 1.2,
        ),
      ),
    );
  }
}

class _RailDivider extends StatelessWidget {
  const _RailDivider();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Divider(
      height: AppSpacing.lg,
      color: theme.colorScheme.outlineVariant,
      indent: AppSpacing.md,
      endIndent: AppSpacing.md,
    );
  }
}

class _SideNavTile extends StatelessWidget {
  const _SideNavTile({
    required this.destination,
    required this.selected,
    required this.expanded,
  });

  final NavDestination destination;
  final bool selected;
  final bool expanded;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final label = destination.label(l10n);
    final scheme = theme.colorScheme;

    final content = Padding(
      padding: EdgeInsets.symmetric(
        horizontal: expanded ? AppSpacing.md : 0,
        vertical: 0,
      ),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        height: 44,
        decoration: BoxDecoration(
          color: selected ? scheme.primaryContainer : Colors.transparent,
          borderRadius: BorderRadius.circular(AppRadii.md),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () => context.go(destination.path),
            borderRadius: BorderRadius.circular(AppRadii.md),
            child: Padding(
              padding: EdgeInsets.only(
                left: expanded ? AppSpacing.sm : 0,
                right: expanded ? AppSpacing.md : 0,
              ),
              child: Row(
                mainAxisAlignment: expanded
                    ? MainAxisAlignment.start
                    : MainAxisAlignment.center,
                children: <Widget>[
                  Icon(
                    selected ? destination.selectedIcon : destination.icon,
                    size: 19,
                    color: selected ? scheme.primary : scheme.onSurfaceVariant,
                  ),
                  if (expanded) ...<Widget>[
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.style(
                          size: 13,
                          weight: selected ? FontWeight.w700 : FontWeight.w500,
                          color: selected
                              ? scheme.primary
                              : scheme.onSurfaceVariant,
                          letterSpacing: 0.1,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );

    return Padding(
      key: ValueKey<String>('nav-${destination.name}'),
      padding: const EdgeInsets.symmetric(vertical: 1.5),
      child: expanded ? content : Tooltip(message: label, child: content),
    );
  }
}

class _LocalWorkspaceCard extends StatelessWidget {
  const _LocalWorkspaceCard();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = AppLocalizations.of(context);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Row(
        children: <Widget>[
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: scheme.primary,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  l10n.shellLocalWorkspace,
                  style: AppTypography.style(
                    size: 11.5,
                    weight: FontWeight.w700,
                    color: scheme.onSurface,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  l10n.shellPhaseBadge,
                  style: AppTypography.style(
                    size: 9.5,
                    weight: FontWeight.w500,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          Text(
            'v${AppConfig.version}',
            style: AppTypography.style(
              size: 9,
              weight: FontWeight.w600,
              color: scheme.onSurfaceVariant.withValues(alpha: 0.7),
            ),
          ),
        ],
      ),
    );
  }
}

class _MobileNavigation extends StatelessWidget {
  const _MobileNavigation({required this.location});

  final String location;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final current = destinationForLocation(location);
    var selectedIndex = NavDestination.mobile.indexOf(
      current ?? NavDestination.dashboard,
    );
    if (location == '/modules' || location.startsWith('/modules/')) {
      selectedIndex = NavDestination.mobile.indexOf(NavDestination.modules);
    }
    if (selectedIndex < 0) {
      selectedIndex = 0;
    }

    return NavigationBar(
      selectedIndex: selectedIndex,
      onDestinationSelected: (index) {
        context.go(NavDestination.mobile[index].path);
      },
      destinations: <Widget>[
        for (final destination in NavDestination.mobile)
          NavigationDestination(
            key: ValueKey<String>('nav-${destination.name}'),
            icon: Icon(destination.icon),
            selectedIcon: Icon(destination.selectedIcon),
            label: destination.shortLabel(l10n),
          ),
      ],
    );
  }
}

String _titleFor(
  AppLocalizations l10n,
  String location,
  NavDestination? destination,
) {
  if (location.startsWith('/modules/')) {
    final id = location.substring('/modules/'.length);
    final name = l10n.moduleName(id);
    if (name != id) {
      return name;
    }
  }
  return destination?.label(l10n) ?? l10n.notFoundTitle;
}
