import 'package:erp_core/erp_core.dart';
import 'package:erp_ui/erp_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/data_providers.dart';
import '../../../core/repository/repository_provider.dart';
import '../../../localization/app_localizations.dart';
import '../../../localization/formatters.dart';
import '../../../widgets/common.dart';
import '../../../widgets/report_table.dart';

class AuditPage extends ConsumerStatefulWidget {
  const AuditPage({super.key});

  @override
  ConsumerState<AuditPage> createState() => _AuditPageState();
}

class _AuditPageState extends ConsumerState<AuditPage> {
  final _search = TextEditingController();
  String _query = '';
  bool _verifying = false;
  int? _verifiedCount;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _verify() async {
    setState(() => _verifying = true);
    try {
      final count = await ref.read(erpRepositoryProvider).verifyAuditChain();
      if (mounted) {
        setState(() => _verifiedCount = count);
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
        setState(() => _verifying = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final entries = ref.watch(auditProvider);

    return SingleChildScrollView(
      key: const Key('audit-page'),
      padding: context.pagePadding,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1200),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              PageHeader(
                eyebrow: l10n.t('Security', 'सुरक्षा'),
                title: l10n.t('Audit trail', 'ऑडिट नोंद'),
                subtitle: l10n.t(
                  'Every financial action is hash-chained. Changing or removing '
                      'an entry breaks the chain and is detected immediately.',
                  'प्रत्येक आर्थिक कृती हॅश-साखळीने जोडलेली आहे. नोंद बदलल्यास किंवा '
                      'हटवल्यास साखळी तुटते आणि लगेच आढळते.',
                ),
                actions: <Widget>[
                  FilledButton.icon(
                    key: const Key('audit-verify'),
                    onPressed: _verifying ? null : _verify,
                    icon: _verifying
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.verified_outlined, size: 18),
                    label: Text(l10n.t('Verify chain', 'साखळी तपासा')),
                  ),
                ],
              ),
              if (_verifiedCount != null) ...<Widget>[
                const SizedBox(height: AppSpacing.lg),
                AppCard(
                  color: AppColors.success.withValues(alpha: 0.08),
                  borderColor: AppColors.success.withValues(alpha: 0.4),
                  child: Row(
                    children: <Widget>[
                      const Icon(
                        Icons.check_circle_rounded,
                        size: 20,
                        color: AppColors.success,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          l10n.t(
                            'Chain verified: $_verifiedCount entries are intact.',
                            'साखळी तपासली: $_verifiedCount नोंदी अखंड आहेत.',
                          ),
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.xl),
              AppCard(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: SearchField(
                  controller: _search,
                  hint: l10n.t(
                    'Search user, action or summary',
                    'वापरकर्ता, कृती किंवा सारांश शोधा',
                  ),
                  onChanged: (value) =>
                      setState(() => _query = value.trim().toLowerCase()),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              AppCard(
                padding: EdgeInsets.zero,
                child: AsyncPanel<List<AuditEntry>>(
                  value: entries,
                  onRetry: () => ref.invalidate(auditProvider),
                  builder: (rows) {
                    final filtered = rows
                        .where((entry) {
                          if (_query.isEmpty) {
                            return true;
                          }
                          return entry.userName.toLowerCase().contains(
                                _query,
                              ) ||
                              entry.action.toLowerCase().contains(_query) ||
                              entry.summary.toLowerCase().contains(_query) ||
                              entry.entityType.toLowerCase().contains(_query);
                        })
                        .toList(growable: false);
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        Padding(
                          padding: const EdgeInsets.all(AppSpacing.xl),
                          child: SectionHeader(
                            title: l10n.t('Recent activity', 'अलीकडील क्रिया'),
                            subtitle: l10n.t(
                              '${filtered.length} entries · newest first',
                              '${filtered.length} नोंदी · नवीनतम आधी',
                            ),
                            trailing: AppBadge(
                              label: l10n.t(
                                'SHA-256 chained',
                                'एसएचए-२५६ साखळी',
                              ),
                              tone: AppBadgeTone.info,
                              icon: Icons.lock_outline_rounded,
                            ),
                          ),
                        ),
                        const Divider(height: 1),
                        Padding(
                          padding: const EdgeInsets.all(AppSpacing.lg),
                          child: ReportTable(
                            minWidth: 980,
                            emptyMessage: l10n.t(
                              'No audit activity yet.',
                              'अजून ऑडिट क्रिया नाही.',
                            ),
                            columns: const <ReportColumn>[
                              ReportColumn('#', flex: 0.6, numeric: true),
                              ReportColumn('When', flex: 1.5),
                              ReportColumn('User', flex: 1.3),
                              ReportColumn('Action', flex: 1.5),
                              ReportColumn('Entity', flex: 1.2),
                              ReportColumn('Summary', flex: 3.4),
                            ],
                            rows: <List<Widget>>[
                              for (final entry in filtered)
                                <Widget>[
                                  Text('${entry.sequence}'),
                                  Text(formatDateTime(entry.occurredAt)),
                                  Text(entry.userName),
                                  Text(
                                    entry.action,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  Text(entry.entityType),
                                  Text(
                                    entry.summary,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                            ],
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
