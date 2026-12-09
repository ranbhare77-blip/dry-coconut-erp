import 'dart:io';

import 'package:erp_core/erp_core.dart';
import 'package:erp_ui/erp_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/data_providers.dart';
import '../../../core/repository/repository_provider.dart';
import '../../../features/auth/application/session_controller.dart';
import '../../../localization/app_localizations.dart';
import '../../../localization/formatters.dart';
import '../../../widgets/common.dart';

class BackupPage extends ConsumerStatefulWidget {
  const BackupPage({super.key});

  @override
  ConsumerState<BackupPage> createState() => _BackupPageState();
}

class _BackupPageState extends ConsumerState<BackupPage> {
  bool _busy = false;

  Future<void> _create() async {
    final l10n = AppLocalizations.of(context);
    setState(() => _busy = true);
    try {
      final backup = await ref.read(erpRepositoryProvider).createBackup();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              l10n.t(
                'Backup created: ${backup.fileName}',
                'बॅकअप तयार: ${backup.fileName}',
              ),
            ),
          ),
        );
        ref.invalidate(backupsProvider);
      }
    } on AppFailure catch (failure) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(failure.message),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _restore(BackupFile backup) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await confirmDialog(
      context,
      title: l10n.t('Restore this backup?', 'हा बॅकअप पुनर्संचयित करायचा?'),
      message: l10n.t(
        'The current workspace will be replaced by ${backup.fileName}. '
            'A safety backup of the current data is created first. '
            'The app closes after restoring; reopen it to use the restored data.',
        '${backup.fileName} द्वारे सध्याचे कार्यक्षेत्र बदलले जाईल. आधी सध्याच्या '
            'डेटाचा सुरक्षा बॅकअप तयार होतो. पुनर्संचयीनंतर ॲप बंद होते; पुन्हा उघडा.',
      ),
      confirmLabel: l10n.t('Restore backup', 'बॅकअप पुनर्संचयित करा'),
      destructive: true,
    );
    if (!confirmed || !mounted) {
      return;
    }
    setState(() => _busy = true);
    try {
      await ref.read(erpRepositoryProvider).restoreBackup(backup.path);
      if (!mounted) {
        return;
      }
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (context) => AlertDialog(
          title: Text(l10n.t('Restore complete', 'पुनर्संचयित पूर्ण')),
          content: Text(
            l10n.t(
              'The restored database is in place. The app will close now so the '
                  'new workspace opens cleanly.',
              'पुनर्संचयित डेटाबेस तयार आहे. नवीन कार्यक्षेत्र स्वच्छ उघडण्यासाठी ॲप आता बंद होईल.',
            ),
          ),
          actions: <Widget>[
            FilledButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(l10n.t('Close app', 'ॲप बंद करा')),
            ),
          ],
        ),
      );
      exit(0);
    } on AppFailure catch (failure) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(failure.message),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final backups = ref.watch(backupsProvider);
    final canManage = ref.watch(canProvider(AppPermission.manageBackups));

    return SingleChildScrollView(
      key: const Key('backup-page'),
      padding: context.pagePadding,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1000),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              PageHeader(
                eyebrow: l10n.t('Data safety', 'डेटा सुरक्षा'),
                title: l10n.t('Backup & restore', 'बॅकअप आणि पुनर्संचयित'),
                subtitle: l10n.t(
                  'Backups are full SQLite snapshots validated with an integrity '
                      'check and the ERP application identifier before use.',
                  'बॅकअप पूर्ण SQLite स्नॅपशॉट आहेत; वापरण्यापूर्वी अखंडता तपासणी आणि '
                      'ईआरपी ॲप ओळखपत्राने पडताळले जातात.',
                ),
                actions: <Widget>[
                  if (canManage)
                    FilledButton.icon(
                      key: const Key('backup-create'),
                      onPressed: _busy ? null : _create,
                      icon: _busy
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.save_alt_rounded, size: 18),
                      label: Text(l10n.t('Create backup', 'बॅकअप तयार करा')),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.xl),
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    SectionHeader(
                      title: l10n.t('What is backed up', 'काय बॅकअप होते'),
                      subtitle: l10n.t(
                        'The complete local workspace: masters, documents, stock, '
                            'journals and the hash-chained audit trail.',
                        'संपूर्ण स्थानिक कार्यक्षेत्र: मास्टर, कागदपत्रे, साठा, जर्नल '
                            'आणि हॅश-साखळी ऑडिट नोंद.',
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    for (final item in <String>[
                      l10n.t(
                        'WAL checkpoint and VACUUM INTO produce one portable file.',
                        'डब्ल्यूएएल चेकपॉइंट आणि VACUUM INTO एक वाहून नेण्यायोग्य फाइल तयार करतात.',
                      ),
                      l10n.t(
                        'quick_check and the DCER application id verify every backup.',
                        'quick_check आणि DCER ॲप आयडी प्रत्येक बॅकअप पडताळतात.',
                      ),
                      l10n.t(
                        'Restore always takes a safety backup of current data first.',
                        'पुनर्संचयित करण्यापूर्वी सध्याच्या डेटाचा सुरक्षा बॅकअप घेतला जातो.',
                      ),
                    ])
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            const Icon(
                              Icons.check_rounded,
                              size: 16,
                              color: AppColors.success,
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: Text(
                                item,
                                style: theme.textTheme.bodySmall,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              AppCard(
                padding: EdgeInsets.zero,
                child: AsyncPanel<List<BackupFile>>(
                  value: backups,
                  onRetry: () => ref.invalidate(backupsProvider),
                  builder: (rows) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        Padding(
                          padding: const EdgeInsets.all(AppSpacing.xl),
                          child: SectionHeader(
                            title: l10n.t('Backup history', 'बॅकअप इतिहास'),
                            subtitle: l10n.t(
                              '${rows.length} verified snapshots on this device',
                              'या उपकरणावर ${rows.length} पडताळलेले स्नॅपशॉट',
                            ),
                          ),
                        ),
                        const Divider(height: 1),
                        if (rows.isEmpty)
                          Padding(
                            padding: const EdgeInsets.all(AppSpacing.xxl),
                            child: EmptyState(
                              icon: Icons.cloud_off_outlined,
                              title: l10n.t(
                                'No backups yet',
                                'अजून बॅकअप नाही',
                              ),
                              message: l10n.t(
                                'Create the first backup to protect this workspace.',
                                'या कार्यक्षेत्राचे संरक्षण करण्यासाठी पहिला बॅकअप तयार करा.',
                              ),
                              action: canManage
                                  ? FilledButton.icon(
                                      onPressed: _busy ? null : _create,
                                      icon: const Icon(
                                        Icons.save_alt_rounded,
                                        size: 18,
                                      ),
                                      label: Text(
                                        l10n.t(
                                          'Create backup',
                                          'बॅकअप तयार करा',
                                        ),
                                      ),
                                    )
                                  : null,
                            ),
                          )
                        else
                          for (
                            var index = 0;
                            index < rows.length;
                            index++
                          ) ...<Widget>[
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.xl,
                                vertical: AppSpacing.md,
                              ),
                              child: Row(
                                children: <Widget>[
                                  Container(
                                    width: 42,
                                    height: 42,
                                    decoration: BoxDecoration(
                                      color:
                                          theme.colorScheme.surfaceContainerLow,
                                      borderRadius: BorderRadius.circular(
                                        AppRadii.md,
                                      ),
                                      border: Border.all(
                                        color: theme.colorScheme.outlineVariant,
                                      ),
                                    ),
                                    child: Icon(
                                      Icons.inventory_2_outlined,
                                      size: 19,
                                      color: theme.colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                  const SizedBox(width: AppSpacing.md),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: <Widget>[
                                        Text(
                                          rows[index].fileName,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: theme.textTheme.bodyMedium
                                              ?.copyWith(
                                                fontWeight: FontWeight.w700,
                                              ),
                                        ),
                                        Text(
                                          '${formatDateTime(rows[index].createdAt)} · '
                                          '${_formatBytes(rows[index].sizeBytes)}',
                                          style: theme.textTheme.bodySmall
                                              ?.copyWith(
                                                color: theme
                                                    .colorScheme
                                                    .onSurfaceVariant,
                                              ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  AppBadge(
                                    label: l10n.t('Verified', 'पडताळले'),
                                    tone: AppBadgeTone.success,
                                  ),
                                  if (canManage) ...<Widget>[
                                    const SizedBox(width: AppSpacing.sm),
                                    OutlinedButton.icon(
                                      onPressed: _busy
                                          ? null
                                          : () => _restore(rows[index]),
                                      icon: const Icon(
                                        Icons.restore_rounded,
                                        size: 16,
                                      ),
                                      label: Text(
                                        l10n.t('Restore', 'पुनर्संचयित'),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            if (index != rows.length - 1)
                              const Divider(height: 1),
                          ],
                      ],
                    );
                  },
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              AppCard(
                color: theme.colorScheme.surfaceContainerLow,
                child: Row(
                  children: <Widget>[
                    Icon(
                      Icons.folder_outlined,
                      size: 18,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        l10n.t(
                          'Backups are stored in the app support folder under '
                              '"backups". Copy them to cloud storage or a computer '
                              'regularly; this workspace does not sync automatically.',
                          'बॅकअप ॲप सपोर्ट फोल्डरमधील "backups" मध्ये साठवले जातात. ते '
                              'नियमितपणे क्लाउड किंवा संगणकावर कॉपी करा; हे कार्यक्षेत्र '
                              'स्वयंचलित सिंक करत नाही.',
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

  String _formatBytes(int bytes) {
    if (bytes < 1024) {
      return '$bytes B';
    }
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
  }
}
