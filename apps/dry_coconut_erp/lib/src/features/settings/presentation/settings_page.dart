import 'package:erp_ui/erp_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/app_router.dart';
import '../../../core/config/app_config.dart';
import '../../../localization/app_localizations.dart';
import '../../../localization/labels.dart';
import '../../auth/application/session_controller.dart';
import '../application/settings_actions.dart';
import '../application/settings_controller.dart';
import '../application/storage_controller.dart';
import '../domain/app_settings.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final settings = ref.watch(settingsControllerProvider);

    final appearance = _AppearanceCard(themeMode: settings.themeMode);
    final language = _LanguageCard(language: settings.language);
    final workspace = const _WorkspaceCard();
    final storage = const _StorageCard();
    final reset = const _ResetCard();

    return SingleChildScrollView(
      key: const Key('settings-page'),
      padding: context.pagePadding,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1280),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              PageHeader(
                eyebrow: l10n.settingsEyebrow,
                title: l10n.settingsTitle,
                subtitle: l10n.settingsSubtitle,
              ),
              const SizedBox(height: AppSpacing.xl),
              LayoutBuilder(
                builder: (context, constraints) {
                  if (constraints.maxWidth < 1040) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        appearance,
                        const SizedBox(height: AppSpacing.xl),
                        language,
                        const SizedBox(height: AppSpacing.xl),
                        const _AccountCard(),
                        const SizedBox(height: AppSpacing.xl),
                        workspace,
                        const SizedBox(height: AppSpacing.xl),
                        storage,
                        const SizedBox(height: AppSpacing.xl),
                        reset,
                      ],
                    );
                  }
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Expanded(
                        flex: 2,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: <Widget>[
                            appearance,
                            const SizedBox(height: AppSpacing.xl),
                            language,
                            const SizedBox(height: AppSpacing.xl),
                            const _AccountCard(),
                          ],
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xl),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: <Widget>[
                            workspace,
                            const SizedBox(height: AppSpacing.xl),
                            storage,
                            const SizedBox(height: AppSpacing.xl),
                            reset,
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

class _AccountCard extends ConsumerWidget {
  const _AccountCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final user = ref.watch(sessionControllerProvider).valueOrNull?.currentUser;

    return AppCard(
      key: const Key('account-card'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SectionHeader(
            title: l10n.settingsAccountTitle,
            subtitle: l10n.settingsAccountBody,
          ),
          const SizedBox(height: AppSpacing.lg),
          if (user == null)
            Text(
              l10n.t('You are not signed in.', 'तुम्ही साइन इन केलेस नाही.'),
              style: theme.textTheme.bodyMedium,
            )
          else
            Row(
              children: <Widget>[
                CircleAvatar(
                  radius: 30,
                  backgroundColor: theme.colorScheme.primaryContainer,
                  child: Text(
                    user.initials,
                    style: AppTypography.style(
                      size: 15,
                      weight: FontWeight.w800,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(user.name, style: theme.textTheme.titleMedium),
                      const SizedBox(height: 2),
                      Text(
                        l10n.roleLabel(user.role),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          const SizedBox(height: AppSpacing.md),
          OutlinedButton.icon(
            key: const Key('sign-out'),
            onPressed: () async {
              await ref.read(sessionControllerProvider.notifier).signOut();
              if (!context.mounted) {
                return;
              }
              context.go(AppRoutes.splash);
            },
            icon: const Icon(Icons.logout_rounded, size: 18),
            label: Text(l10n.t('Sign out', 'साइन आउट')),
          ),
        ],
      ),
    );
  }
}

class _AppearanceCard extends ConsumerWidget {
  const _AppearanceCard({required this.themeMode});

  final ThemeMode themeMode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SectionHeader(
            title: l10n.settingsAppearanceTitle,
            subtitle: l10n.settingsAppearanceBody,
          ),
          const SizedBox(height: AppSpacing.xl),
          Row(
            children: <Widget>[
              Expanded(
                child: _ChoiceTile(
                  key: const Key('theme-system'),
                  icon: Icons.brightness_auto_outlined,
                  label: l10n.settingsThemeSystem,
                  selected: themeMode == ThemeMode.system,
                  onTap: () => applyThemeMode(context, ref, ThemeMode.system),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _ChoiceTile(
                  key: const Key('theme-light'),
                  icon: Icons.light_mode_outlined,
                  label: l10n.settingsThemeLight,
                  selected: themeMode == ThemeMode.light,
                  onTap: () => applyThemeMode(context, ref, ThemeMode.light),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _ChoiceTile(
                  key: const Key('theme-dark'),
                  icon: Icons.dark_mode_outlined,
                  label: l10n.settingsThemeDark,
                  selected: themeMode == ThemeMode.dark,
                  onTap: () => applyThemeMode(context, ref, ThemeMode.dark),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ChoiceTile extends StatelessWidget {
  const _ChoiceTile({
    super.key,
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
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
        borderRadius: BorderRadius.circular(AppRadii.md),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          height: 86,
          decoration: BoxDecoration(
            color: selected
                ? theme.colorScheme.primaryContainer
                : theme.colorScheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(AppRadii.md),
            border: Border.all(
              color: selected
                  ? theme.colorScheme.primary
                  : theme.colorScheme.outlineVariant,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Icon(
                icon,
                size: 21,
                color: selected
                    ? theme.colorScheme.primary
                    : theme.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.style(
                  size: 12,
                  weight: selected ? FontWeight.w800 : FontWeight.w600,
                  color: selected
                      ? theme.colorScheme.primary
                      : theme.colorScheme.onSurface,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LanguageCard extends ConsumerWidget {
  const _LanguageCard({required this.language});

  final AppLanguage language;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SectionHeader(
            title: l10n.settingsLanguageTitle,
            subtitle: l10n.settingsLanguageBody,
          ),
          const SizedBox(height: AppSpacing.xl),
          Row(
            children: <Widget>[
              Expanded(
                child: _LanguageTile(
                  key: const Key('language-english'),
                  badge: 'EN',
                  label: l10n.settingsLanguageEnglish,
                  hint: l10n.settingsLanguageEnglishHint,
                  selected: language == AppLanguage.english,
                  onTap: () => applyLanguage(context, ref, AppLanguage.english),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: _LanguageTile(
                  key: const Key('language-marathi'),
                  badge: 'मर',
                  label: l10n.settingsLanguageMarathi,
                  hint: l10n.settingsLanguageMarathiHint,
                  selected: language == AppLanguage.marathi,
                  onTap: () => applyLanguage(context, ref, AppLanguage.marathi),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _LanguageTile extends StatelessWidget {
  const _LanguageTile({
    super.key,
    required this.badge,
    required this.label,
    required this.hint,
    required this.selected,
    required this.onTap,
  });

  final String badge;
  final String label;
  final String hint;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadii.md),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: selected
                ? theme.colorScheme.primaryContainer
                : theme.colorScheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(AppRadii.md),
            border: Border.all(
              color: selected
                  ? theme.colorScheme.primary
                  : theme.colorScheme.outlineVariant,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: <Widget>[
              Container(
                width: 36,
                height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: selected
                      ? theme.colorScheme.primary
                      : theme.colorScheme.surface,
                  borderRadius: BorderRadius.circular(AppRadii.sm),
                  border: Border.all(
                    color: selected
                        ? theme.colorScheme.primary
                        : theme.colorScheme.outlineVariant,
                  ),
                ),
                child: Text(
                  badge,
                  style: AppTypography.style(
                    size: 11,
                    weight: FontWeight.w800,
                    color: selected
                        ? theme.colorScheme.onPrimary
                        : theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(label, style: theme.textTheme.titleSmall),
                    const SizedBox(height: 2),
                    Text(
                      hint,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              if (selected)
                Icon(
                  Icons.check_circle_rounded,
                  size: 18,
                  color: theme.colorScheme.primary,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WorkspaceCard extends StatelessWidget {
  const _WorkspaceCard();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SectionHeader(
            title: l10n.settingsWorkspaceTitle,
            subtitle: l10n.settingsWorkspaceBody,
          ),
          const SizedBox(height: AppSpacing.lg),
          _InfoRow(
            icon: Icons.check_circle_outline_rounded,
            label: l10n.settingsVersionLabel,
            value: AppConfig.versionLabel,
          ),
          _InfoRow(
            icon: Icons.desktop_windows_outlined,
            label: l10n.settingsPlatformLabel,
            value: AppConfig.platformLabel,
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
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Icon(
                  Icons.info_outline_rounded,
                  size: 16,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    l10n.settingsPhaseNote,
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
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    super.key,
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
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(icon, size: 16, color: theme.colorScheme.onSurfaceVariant),
          const SizedBox(width: AppSpacing.sm),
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
                Text(value, style: theme.textTheme.titleSmall),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StorageCard extends ConsumerWidget {
  const _StorageCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final workspace = ref.watch(workspaceMetadataProvider);
    final async = ref.watch(storageDiagnosticsControllerProvider);
    final diagnostics = async.valueOrNull;

    return AppCard(
      key: const Key('storage-card'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SectionHeader(
            title: l10n.settingsStorageTitle,
            subtitle: l10n.settingsStorageBody,
            trailing: diagnostics == null
                ? null
                : AppBadge(
                    label: diagnostics.isHealthy
                        ? l10n.settingsStorageHealthy
                        : l10n.settingsStorageAttention,
                    tone: diagnostics.isHealthy
                        ? AppBadgeTone.success
                        : AppBadgeTone.danger,
                    icon: diagnostics.isHealthy
                        ? Icons.check_circle_rounded
                        : Icons.error_outline_rounded,
                  ),
          ),
          const SizedBox(height: AppSpacing.lg),
          if (async.isLoading)
            ClipRRect(
              borderRadius: BorderRadius.circular(AppRadii.pill),
              child: const LinearProgressIndicator(minHeight: 3),
            ),
          if (diagnostics == null)
            async.hasError
                ? _StorageError(
                    onRetry: () => ref
                        .read(storageDiagnosticsControllerProvider.notifier)
                        .refresh(),
                  )
                : Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: AppSpacing.lg,
                    ),
                    child: Row(
                      children: <Widget>[
                        SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: theme.colorScheme.primary,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Text(
                            l10n.settingsStorageLoading,
                            style: theme.textTheme.bodySmall,
                          ),
                        ),
                      ],
                    ),
                  )
          else ...<Widget>[
            _InfoRow(
              key: const Key('storage-schema'),
              icon: Icons.account_tree_outlined,
              label: l10n.settingsStorageSchema,
              value: '${diagnostics.schemaVersion}',
            ),
            _InfoRow(
              key: const Key('storage-engine'),
              icon: Icons.memory_rounded,
              label: l10n.settingsStorageEngine,
              value:
                  'SQLite ${diagnostics.sqliteVersion} · '
                  '${diagnostics.journalMode.toUpperCase()}',
            ),
            _InfoRow(
              key: const Key('storage-size'),
              icon: Icons.sd_storage_outlined,
              label: l10n.settingsStorageSize,
              value: _formatBytes(diagnostics.databaseBytes),
            ),
            _InfoRow(
              key: const Key('storage-installation'),
              icon: Icons.fingerprint_rounded,
              label: l10n.settingsStorageInstallation,
              value: workspace.installationId,
            ),
            _InfoRow(
              icon: Icons.event_outlined,
              label: l10n.settingsStorageCreated,
              value: _formatTimestamp(workspace.createdAt),
            ),
            _InfoRow(
              icon: Icons.history_rounded,
              label: l10n.settingsStorageLastOpened,
              value: _formatTimestamp(workspace.lastOpenedAt),
            ),
            _InfoRow(
              key: const Key('storage-integrity'),
              icon: Icons.verified_outlined,
              label: l10n.settingsStorageIntegrity,
              value: diagnostics.isHealthy
                  ? '${diagnostics.fullCheck ? l10n.settingsStorageFullPassed : l10n.settingsStorageQuickPassed}'
                        ' · ${l10n.storageCheckedAt(_formatTimestamp(diagnostics.checkedAt))}'
                  : l10n.settingsStorageFailed,
            ),
            if (!diagnostics.isHealthy) ...<Widget>[
              const SizedBox(height: AppSpacing.sm),
              for (final message in <String>[
                if (!diagnostics.foreignKeysEnabled)
                  l10n.settingsStorageForeignKeysDisabled,
                ...diagnostics.integrityErrors,
                ...diagnostics.foreignKeyErrors,
              ].take(5))
                Padding(
                  padding: const EdgeInsets.only(
                    left: 24,
                    bottom: AppSpacing.xs,
                  ),
                  child: Text(
                    message,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.error,
                    ),
                  ),
                ),
            ],
            const SizedBox(height: AppSpacing.lg),
            OutlinedButton.icon(
              key: const Key('storage-integrity-button'),
              onPressed: async.isLoading
                  ? null
                  : () => ref
                        .read(storageDiagnosticsControllerProvider.notifier)
                        .verify(),
              icon: const Icon(Icons.fact_check_outlined, size: 18),
              label: Text(l10n.settingsStorageVerify),
            ),
          ],
        ],
      ),
    );
  }
}

class _StorageError extends StatelessWidget {
  const _StorageError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    return Container(
      margin: const EdgeInsets.only(top: AppSpacing.sm),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: theme.colorScheme.errorContainer,
        borderRadius: BorderRadius.circular(AppRadii.sm),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(
            Icons.error_outline_rounded,
            size: 18,
            color: theme.colorScheme.onErrorContainer,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  l10n.settingsStorageError,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onErrorContainer,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                TextButton(
                  key: const Key('storage-refresh-button'),
                  onPressed: onRetry,
                  child: Text(l10n.settingsStorageRefresh),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

String _formatTimestamp(DateTime value) {
  final local = value.toLocal();
  String two(int number) => number.toString().padLeft(2, '0');
  return '${local.year}-${two(local.month)}-${two(local.day)} '
      '${two(local.hour)}:${two(local.minute)}';
}

String _formatBytes(int bytes) {
  if (bytes < 1024) {
    return '$bytes B';
  }
  final kilobytes = bytes / 1024;
  if (kilobytes < 1024) {
    return '${kilobytes.toStringAsFixed(1)} KB';
  }
  return '${(kilobytes / 1024).toStringAsFixed(1)} MB';
}

class _ResetCard extends ConsumerWidget {
  const _ResetCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SectionHeader(title: l10n.settingsResetTitle),
          const SizedBox(height: AppSpacing.sm),
          Text(
            l10n.settingsResetBody,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          OutlinedButton.icon(
            key: const Key('reset-preferences'),
            onPressed: () => _confirmReset(context, ref),
            icon: const Icon(Icons.restart_alt_rounded, size: 18),
            label: Text(l10n.settingsResetAction),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmReset(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.settingsResetDialogTitle),
        content: Text(l10n.settingsResetDialogBody),
        actions: <Widget>[
          TextButton(
            key: const Key('reset-cancel'),
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            key: const Key('reset-confirm'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.settingsResetConfirm),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) {
      return;
    }
    final reset = await resetPreferences(context, ref);
    if (!reset || !context.mounted) {
      return;
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(l10n.settingsResetDone)));
  }
}
