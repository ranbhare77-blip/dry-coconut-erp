import 'package:erp_core/erp_core.dart';
import 'package:erp_ui/erp_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/app_router.dart';
import '../../../core/providers/data_providers.dart';
import '../../../core/repository/repository_provider.dart';
import '../../../localization/app_localizations.dart';
import '../../../localization/formatters.dart';
import '../../../localization/labels.dart';
import '../../../widgets/common.dart';
import '../../../widgets/report_table.dart';
import '../../auth/application/session_controller.dart';
import 'document_editor_dialog.dart';

class DocumentDetailPage extends ConsumerWidget {
  const DocumentDetailPage({super.key, required this.documentId});

  final String documentId;

  void _refresh(WidgetRef ref) {
    ref.invalidate(documentProvider(documentId));
    ref.invalidate(documentsProvider);
    ref.invalidate(dashboardProvider);
    ref.invalidate(pendingApprovalProvider);
    ref.invalidate(stockProvider(null));
    ref.invalidate(partyBalancesProvider(null));
    ref.invalidate(outstandingProvider(PartyKind.customer));
    ref.invalidate(outstandingProvider(PartyKind.supplier));
    ref.invalidate(trialBalanceProvider);
    ref.invalidate(accountLedgerProvider);
    refreshReports(ref);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final document = ref.watch(documentProvider(documentId));

    return AsyncPanel<TradingDocument?>(
      value: document,
      onRetry: () => ref.invalidate(documentProvider(documentId)),
      builder: (value) {
        if (value == null) {
          return Center(
            child: EmptyState(
              icon: Icons.search_off_rounded,
              title: l10n.t('Document not found', 'कागदपत्र सापडले नाही'),
              message: l10n.t(
                'This document may have been removed from the local workspace.',
                'हे कागदपत्र स्थानिक कार्यक्षेत्रातून काढले असावे.',
              ),
              action: OutlinedButton.icon(
                onPressed: () => context.go(AppRoutes.dashboard),
                icon: const Icon(Icons.arrow_back_rounded, size: 18),
                label: Text(l10n.t('Dashboard', 'डॅशबोर्ड')),
              ),
            ),
          );
        }
        return _DocumentView(document: value, onChanged: () => _refresh(ref));
      },
    );
  }
}

class _DocumentView extends ConsumerWidget {
  const _DocumentView({required this.document, required this.onChanged});

  final TradingDocument document;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final actor = ref.watch(sessionControllerProvider).valueOrNull?.currentUser;
    final canApprove =
        actor != null &&
        actor.can(
          document.type.isPurchase
              ? AppPermission.approvePurchase
              : AppPermission.approveSales,
        );
    final canCreate =
        actor != null &&
        actor.can(
          document.type.isPurchase
              ? AppPermission.createPurchase
              : AppPermission.createSales,
        );
    final status = document.status;

    Future<void> run(Future<void> Function() action, String success) async {
      await runAction(context, action, success: success);
      if (context.mounted) {
        onChanged();
      }
    }

    return SingleChildScrollView(
      key: const Key('document-detail-page'),
      padding: context.pagePadding,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1120),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              PageHeader(
                eyebrow: l10n.documentTypeLabel(document.type),
                title: document.displayNumber,
                subtitle: <String>[
                  document.partyName,
                  formatDate(document.date),
                  document.warehouseName,
                ].where((part) => part.isNotEmpty).join(' · '),
                actions: <Widget>[
                  OutlinedButton.icon(
                    onPressed: () => context.go(
                      document.type.isPurchase
                          ? AppRoutes.purchases
                          : AppRoutes.sales,
                    ),
                    icon: const Icon(Icons.arrow_back_rounded, size: 18),
                    label: Text(l10n.commonBack),
                  ),
                  if (document.isEditable && canCreate)
                    OutlinedButton.icon(
                      key: const Key('document-edit'),
                      onPressed: () async {
                        final saved = await showDocumentEditor(
                          context,
                          type: document.type,
                          existing: document,
                        );
                        if (saved == true) {
                          onChanged();
                        }
                      },
                      icon: const Icon(Icons.edit_outlined, size: 18),
                      label: Text(l10n.t('Edit', 'संपादित करा')),
                    ),
                  if (status == DocumentStatus.pendingApproval && canApprove)
                    FilledButton.icon(
                      key: const Key('document-approve'),
                      onPressed: () => run(
                        () => ref
                            .read(erpRepositoryProvider)
                            .approveDocument(
                              documentId: document.id,
                              actor: actor,
                            ),
                        l10n.t(
                          'Document approved and posted.',
                          'कागदपत्र मंजूर आणि नोंद झाले.',
                        ),
                      ),
                      icon: const Icon(Icons.verified_outlined, size: 18),
                      label: Text(l10n.t('Approve & post', 'मंजूर आणि नोंदवा')),
                    ),
                  if (status == DocumentStatus.approved && canApprove)
                    OutlinedButton.icon(
                      key: const Key('document-cancel'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: theme.colorScheme.error,
                      ),
                      onPressed: () async {
                        final reason = await promptTextDialog(
                          context,
                          title: l10n.t(
                            'Cancel this document?',
                            'हे कागदपत्र रद्द करायचे?',
                          ),
                          label: l10n.t(
                            'Cancellation reason',
                            'रद्द करण्याचे कारण',
                          ),
                          confirmLabel: l10n.t(
                            'Cancel document',
                            'कागदपत्र रद्द करा',
                          ),
                        );
                        if (reason == null || !context.mounted) {
                          return;
                        }
                        await run(
                          () => ref
                              .read(erpRepositoryProvider)
                              .cancelDocument(
                                documentId: document.id,
                                actor: actor,
                                reason: reason,
                              ),
                          l10n.t(
                            'Document cancelled and reversed.',
                            'कागदपत्र रद्द आणि उलट नोंद झाली.',
                          ),
                        );
                      },
                      icon: const Icon(Icons.block_rounded, size: 18),
                      label: Text(
                        l10n.t('Cancel document', 'कागदपत्र रद्द करा'),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: <Widget>[
                  AppBadge(
                    label: l10n.documentStatusLabel(status),
                    tone: documentTone(status),
                  ),
                  if (status == DocumentStatus.approved &&
                      document.allocatedPaise > 0)
                    AppBadge(
                      label: l10n.t(
                        '${formatMoney(document.allocatedPaise)} settled',
                        '${formatMoney(document.allocatedPaise)} चुकते',
                      ),
                      tone: AppBadgeTone.success,
                    ),
                  if (document.originalDocumentId != null)
                    AppBadge(
                      label: l10n.t(
                        'Against ${document.originalDocumentNumber ?? 'invoice'}',
                        '${document.originalDocumentNumber ?? 'बीजक'} विरुद्ध',
                      ),
                      tone: AppBadgeTone.info,
                      icon: Icons.link_rounded,
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.xl),
              LayoutBuilder(
                builder: (context, constraints) {
                  final info = AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        SectionHeader(
                          dense: true,
                          title: l10n.t('Document details', 'कागदपत्र तपशील'),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        LabeledValue(
                          label: l10n.t('Party', 'पक्षकार'),
                          value: document.partyName,
                          icon: Icons.person_outline_rounded,
                        ),
                        LabeledValue(
                          label: l10n.t('Warehouse', 'गोदाम'),
                          value: document.warehouseName,
                          icon: Icons.warehouse_outlined,
                        ),
                        LabeledValue(
                          label: l10n.t('Document date', 'कागदपत्र तारीख'),
                          value: formatDate(document.date),
                          icon: Icons.event_outlined,
                        ),
                        LabeledValue(
                          label: l10n.t('Due date', 'देय तारीख'),
                          value: formatDate(document.dueDate),
                          icon: Icons.schedule_outlined,
                        ),
                        LabeledValue(
                          label: l10n.t('Reference', 'संदर्भ'),
                          value: document.referenceNumber.isEmpty
                              ? '—'
                              : document.referenceNumber,
                          icon: Icons.tag_rounded,
                        ),
                        LabeledValue(
                          label: l10n.t('Place of supply', 'पुरवठा स्थळ'),
                          value: document.placeOfSupplyStateCode,
                          icon: Icons.place_outlined,
                        ),
                      ],
                    ),
                  );
                  final audit = AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        SectionHeader(
                          dense: true,
                          title: l10n.t('Approval trail', 'मंजुरी नोंद'),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        LabeledValue(
                          label: l10n.t('Created by', 'तयार करणारे'),
                          value: document.createdByName,
                          icon: Icons.edit_note_rounded,
                        ),
                        LabeledValue(
                          label: l10n.t('Created at', 'तयार केल्याची वेळ'),
                          value: formatDateTime(document.createdAt),
                          icon: Icons.history_rounded,
                        ),
                        LabeledValue(
                          label: l10n.t('Approved by', 'मंजूर करणारे'),
                          value: document.approvedByName ?? '—',
                          icon: Icons.verified_user_outlined,
                        ),
                        LabeledValue(
                          label: l10n.t('Approved at', 'मंजुरीची वेळ'),
                          value: document.approvedAt == null
                              ? '—'
                              : formatDateTime(document.approvedAt!),
                          icon: Icons.event_available_outlined,
                        ),
                        if (document.cancellationReason != null)
                          LabeledValue(
                            label: l10n.t('Reason', 'कारण'),
                            value: document.cancellationReason!,
                            icon: Icons.info_outline_rounded,
                          ),
                        if (document.notes.isNotEmpty)
                          LabeledValue(
                            label: l10n.t('Notes', 'टिप्पणी'),
                            value: document.notes,
                            icon: Icons.notes_rounded,
                          ),
                      ],
                    ),
                  );
                  if (constraints.maxWidth >= 900) {
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Expanded(child: info),
                        const SizedBox(width: AppSpacing.lg),
                        Expanded(child: audit),
                      ],
                    );
                  }
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      info,
                      const SizedBox(height: AppSpacing.lg),
                      audit,
                    ],
                  );
                },
              ),
              const SizedBox(height: AppSpacing.xl),
              AppCard(
                padding: EdgeInsets.zero,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.xl,
                        AppSpacing.xl,
                        AppSpacing.xl,
                        AppSpacing.sm,
                      ),
                      child: SectionHeader(
                        title: l10n.t('Line items', 'ओळी'),
                        subtitle: l10n.t(
                          'KG, pieces and bags are independent quantities. '
                              'The rate is per the product unit.',
                          'किलो, नग आणि गोणी स्वतंत्र परिमाण आहेत. दर उत्पादनाच्या एककानुसार आहे.',
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.lg,
                      ),
                      child: ReportTable(
                        minWidth: 820,
                        columns: <ReportColumn>[
                          const ReportColumn('Product', flex: 3),
                          const ReportColumn('KG', flex: 1, numeric: true),
                          const ReportColumn('Pieces', flex: 1, numeric: true),
                          const ReportColumn('Bags', flex: 1, numeric: true),
                          const ReportColumn('Rate', flex: 1, numeric: true),
                          const ReportColumn(
                            'Taxable',
                            flex: 1.4,
                            numeric: true,
                          ),
                          const ReportColumn('GST', flex: 1.4, numeric: true),
                          const ReportColumn('Total', flex: 1.4, numeric: true),
                        ],
                        rows: <List<Widget>>[
                          for (final line in document.lines)
                            <Widget>[
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(
                                    line.description.isEmpty
                                        ? line.productId
                                        : line.description,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  Text(
                                    '${(line.gstRateBasisPoints / 100).toStringAsFixed(2)}% GST',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: theme.colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                              Text(formatQty(line.qtyKg)),
                              Text(formatQty(line.qtyPieces)),
                              Text(formatQty(line.qtyBags)),
                              Text(formatMoney(line.ratePaise)),
                              Text(formatMoney(line.taxablePaise)),
                              Text(
                                formatMoney(
                                  line.cgstPaise +
                                      line.sgstPaise +
                                      line.igstPaise,
                                ),
                              ),
                              Text(
                                formatMoney(line.totalPaise),
                                style: theme.textTheme.bodySmall?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Padding(
                      padding: const EdgeInsets.all(AppSpacing.xl),
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 360),
                          child: Column(
                            children: <Widget>[
                              _TotalRow(
                                label: l10n.t('Subtotal', 'उपबेरीज'),
                                paise: document.subtotalPaise,
                              ),
                              _TotalRow(
                                label: l10n.t('Discount', 'सूट'),
                                paise: document.discountPaise,
                              ),
                              _TotalRow(
                                label: l10n.t('Taxable value', 'करपात्र मूल्य'),
                                paise: document.taxablePaise,
                              ),
                              if (document.igstPaise != 0)
                                _TotalRow(
                                  label: l10n.t('IGST', 'आयजीएसटी'),
                                  paise: document.igstPaise,
                                )
                              else ...<Widget>[
                                _TotalRow(
                                  label: l10n.t('CGST', 'सीजीएसटी'),
                                  paise: document.cgstPaise,
                                ),
                                _TotalRow(
                                  label: l10n.t('SGST', 'एसजीएसटी'),
                                  paise: document.sgstPaise,
                                ),
                              ],
                              _TotalRow(
                                label: l10n.t('Round off', 'पूर्णांकन'),
                                paise: document.roundOffPaise,
                              ),
                              const Divider(),
                              _TotalRow(
                                label: l10n.t('Grand total', 'एकूण'),
                                paise: document.totalPaise,
                                strong: true,
                              ),
                              if (document.allocatedPaise > 0)
                                _TotalRow(
                                  label: l10n.t('Settled', 'चुकते'),
                                  paise: document.allocatedPaise,
                                ),
                              if (document.allocatedPaise > 0)
                                _TotalRow(
                                  label: l10n.t('Outstanding', 'बाकी'),
                                  paise:
                                      document.totalPaise -
                                      document.allocatedPaise,
                                  strong: true,
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (status == DocumentStatus.pendingApproval &&
                  canApprove) ...<Widget>[
                const SizedBox(height: AppSpacing.lg),
                Align(
                  alignment: Alignment.centerRight,
                  child: OutlinedButton.icon(
                    key: const Key('document-reject'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: theme.colorScheme.error,
                    ),
                    onPressed: () async {
                      final reason = await promptTextDialog(
                        context,
                        title: l10n.t(
                          'Reject this document?',
                          'हे कागदपत्र नाकारायचे?',
                        ),
                        label: l10n.t('Rejection reason', 'नाकारण्याचे कारण'),
                        confirmLabel: l10n.t('Reject', 'नाकारा'),
                      );
                      if (reason == null || !context.mounted) {
                        return;
                      }
                      await run(
                        () => ref
                            .read(erpRepositoryProvider)
                            .rejectDocument(
                              documentId: document.id,
                              actor: actor,
                              reason: reason,
                            ),
                        l10n.t('Document rejected.', 'कागदपत्र नाकारले.'),
                      );
                    },
                    icon: const Icon(Icons.close_rounded, size: 18),
                    label: Text(l10n.t('Reject', 'नाकारा')),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _TotalRow extends StatelessWidget {
  const _TotalRow({
    required this.label,
    required this.paise,
    this.strong = false,
  });

  final String label;
  final int paise;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Text(
              label,
              style:
                  (strong
                          ? theme.textTheme.titleSmall
                          : theme.textTheme.bodySmall)
                      ?.copyWith(
                        color: strong
                            ? theme.colorScheme.onSurface
                            : theme.colorScheme.onSurfaceVariant,
                        fontWeight: strong ? FontWeight.w800 : FontWeight.w500,
                      ),
            ),
          ),
          MoneyText(
            paise,
            size: strong ? 17 : 13,
            weight: strong ? FontWeight.w800 : FontWeight.w600,
          ),
        ],
      ),
    );
  }
}
