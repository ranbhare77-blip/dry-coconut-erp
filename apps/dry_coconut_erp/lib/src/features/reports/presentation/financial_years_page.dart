import 'package:erp_core/erp_core.dart';
import 'package:erp_ui/erp_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/data_providers.dart';
import '../../../core/repository/repository_provider.dart';
import '../../../localization/app_localizations.dart';
import '../../../localization/formatters.dart';
import '../../../widgets/common.dart';
import '../../auth/application/session_controller.dart';

class FinancialYearsPage extends ConsumerWidget {
  const FinancialYearsPage({super.key});

  Future<void> _toggle(
    BuildContext context,
    WidgetRef ref,
    FinancialYearRecord record,
  ) async {
    final l10n = AppLocalizations.of(context);
    final closing = !record.isClosed;
    final confirmed = await confirmDialog(
      context,
      title: closing
          ? l10n.t(
              'Close ${record.year.label}?',
              '${record.year.label} बंद करायचे?',
            )
          : l10n.t(
              'Reopen ${record.year.label}?',
              '${record.year.label} पुन्हा उघडायचे?',
            ),
      message: closing
          ? l10n.t(
              'Closing locks the year against new postings. Finish all drafts '
                  'and pending approvals first. The audit trail is preserved.',
              'बंद केल्यास त्या वर्षात नवीन नोंदी थांबतात. आधी सर्व मसुदे आणि '
                  'प्रलंबित मंजुरी पूर्ण करा. ऑडिट नोंद जतन राहते.',
            )
          : l10n.t(
              'Reopening allows new postings in this year. Existing records stay '
                  'unchanged.',
              'पुन्हा उघडल्यास या वर्षात नवीन नोंदी करता येतील. विद्यमान नोंदी '
                  'बदलत नाहीत.',
            ),
      confirmLabel: closing
          ? l10n.t('Close year', 'वर्ष बंद करा')
          : l10n.t('Reopen year', 'वर्ष पुन्हा उघडा'),
      destructive: closing,
    );
    if (!confirmed || !context.mounted) {
      return;
    }
    final actor = ref.read(currentUserProvider);
    await runAction(
      context,
      () => ref
          .read(erpRepositoryProvider)
          .setFinancialYearClosed(
            startYear: record.year.startYear,
            closed: closing,
            actor: actor,
          ),
      success: closing
          ? l10n.t('Financial year closed.', 'आर्थिक वर्ष बंद झाले.')
          : l10n.t('Financial year reopened.', 'आर्थिक वर्ष पुन्हा उघडले.'),
    );
    if (context.mounted) {
      ref.invalidate(financialYearsProvider);
      ref.invalidate(dashboardProvider);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final years = ref.watch(financialYearsProvider);
    final canManage = ref.watch(canProvider(AppPermission.manageSettings));

    return SingleChildScrollView(
      key: const Key('financial-years-page'),
      padding: context.pagePadding,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              PageHeader(
                eyebrow: l10n.t('Accounting periods', 'लेखा कालावधी'),
                title: l10n.t('Financial years', 'आर्थिक वर्षे'),
                subtitle: l10n.t(
                  'Close a year once its books are final. Closed years reject '
                      'new documents, vouchers and journals on every device.',
                  'पुस्तके अंतिम झाल्यावर वर्ष बंद करा. बंद वर्षात नवीन कागदपत्रे, '
                      'व्हाउचर आणि जर्नल सर्व उपकरणांवर नाकारली जातात.',
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              AsyncPanel<List<FinancialYearRecord>>(
                value: years,
                onRetry: () => ref.invalidate(financialYearsProvider),
                builder: (rows) {
                  return AppCard(
                    padding: EdgeInsets.zero,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        Padding(
                          padding: const EdgeInsets.all(AppSpacing.xl),
                          child: SectionHeader(
                            title: l10n.t('Year status', 'वर्ष स्थिती'),
                            subtitle: l10n.t(
                              'The current year is shown with future and prior years.',
                              'चालू वर्षासह मागील आणि पुढील वर्षे दाखवली आहेत.',
                            ),
                          ),
                        ),
                        const Divider(height: 1),
                        for (
                          var index = 0;
                          index < rows.length;
                          index++
                        ) ...<Widget>[
                          _YearRow(
                            record: rows[index],
                            canManage: canManage,
                            onToggle: () => _toggle(context, ref, rows[index]),
                          ),
                          if (index != rows.length - 1)
                            const Divider(height: 1),
                        ],
                      ],
                    ),
                  );
                },
              ),
              const SizedBox(height: AppSpacing.lg),
              AppCard(
                color: theme.colorScheme.surfaceContainerLow,
                child: Row(
                  children: <Widget>[
                    Icon(
                      Icons.event_available_outlined,
                      size: 18,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        l10n.t(
                          'Financial years run from 1 April to 31 March. '
                              'Document numbers are allocated per year and never reused.',
                          'आर्थिक वर्षे १ एप्रिल ते ३१ मार्च असतात. कागदपत्र क्रमांक '
                              'प्रत्येक वर्षासाठी दिले जातात आणि पुन्हा वापरले जात नाहीत.',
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

class _YearRow extends StatelessWidget {
  const _YearRow({
    required this.record,
    required this.canManage,
    required this.onToggle,
  });

  final FinancialYearRecord record;
  final bool canManage;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final isCurrent =
        record.year.startYear ==
        FinancialYear.forDate(DateTime.now()).startYear;
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xl,
        vertical: AppSpacing.md,
      ),
      child: Row(
        children: <Widget>[
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: record.isClosed
                  ? theme.colorScheme.surfaceContainerLow
                  : theme.colorScheme.primaryContainer,
              borderRadius: BorderRadius.circular(AppRadii.md),
              border: Border.all(color: theme.colorScheme.outlineVariant),
            ),
            child: Icon(
              record.isClosed
                  ? Icons.lock_outline_rounded
                  : Icons.lock_open_rounded,
              size: 21,
              color: record.isClosed
                  ? theme.colorScheme.onSurfaceVariant
                  : theme.colorScheme.primary,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Text(record.year.label, style: theme.textTheme.titleSmall),
                    const SizedBox(width: AppSpacing.sm),
                    if (isCurrent)
                      AppBadge(
                        label: l10n.t('Current', 'चालू'),
                        tone: AppBadgeTone.info,
                      ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  record.isClosed
                      ? l10n.t(
                          'Closed${record.closedByName == null ? '' : ' by ${record.closedByName}'}'
                              '${record.closedAt == null ? '' : ' · ${formatDate(record.closedAt!)}'}',
                          'बंद${record.closedByName == null ? '' : ' — ${record.closedByName}'}'
                              '${record.closedAt == null ? '' : ' · ${formatDate(record.closedAt!)}'}',
                        )
                      : l10n.t('Open for posting', 'नोंदीसाठी उघडे'),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          AppBadge(
            label: record.isClosed
                ? l10n.t('Closed', 'बंद')
                : l10n.t('Open', 'उघडे'),
            tone: record.isClosed ? AppBadgeTone.neutral : AppBadgeTone.success,
          ),
          if (canManage) ...<Widget>[
            const SizedBox(width: AppSpacing.sm),
            OutlinedButton(
              onPressed: onToggle,
              child: Text(
                record.isClosed
                    ? l10n.t('Reopen', 'पुन्हा उघडा')
                    : l10n.t('Close year', 'वर्ष बंद करा'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
