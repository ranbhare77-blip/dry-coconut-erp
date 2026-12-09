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
import '../../auth/application/session_controller.dart';

class ApprovalsPage extends ConsumerStatefulWidget {
  const ApprovalsPage({super.key});

  @override
  ConsumerState<ApprovalsPage> createState() => _ApprovalsPageState();
}

class _ApprovalsPageState extends ConsumerState<ApprovalsPage> {
  final _search = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _refresh() {
    ref.invalidate(documentsProvider);
    ref.invalidate(vouchersProvider);
    ref.invalidate(documentProvider);
    ref.invalidate(pendingApprovalProvider);
    ref.invalidate(dashboardProvider);
    ref.invalidate(stockProvider);
    ref.invalidate(partyBalancesProvider);
    ref.invalidate(outstandingProvider);
    refreshReports(ref);
  }

  bool _canApproveDoc(AppUser? actor, DocumentType type) {
    if (actor == null) {
      return false;
    }
    return actor.can(
      type.isPurchase
          ? AppPermission.approvePurchase
          : AppPermission.approveSales,
    );
  }

  Future<void> _approveDocument(TradingDocument document) async {
    final actor = ref.read(currentUserProvider);
    final l10n = AppLocalizations.of(context);
    await runAction(
      context,
      () => ref
          .read(erpRepositoryProvider)
          .approveDocument(documentId: document.id, actor: actor),
      success: l10n.t(
        'Document approved and posted.',
        'कागदपत्र मंजूर आणि नोंद झाले.',
      ),
    );
    if (mounted) {
      _refresh();
    }
  }

  Future<void> _rejectDocument(TradingDocument document) async {
    final reason = await promptTextDialog(
      context,
      title: AppLocalizations.of(
        context,
      ).t('Reject this document?', 'हे कागदपत्र नाकारायचे?'),
      label: AppLocalizations.of(
        context,
      ).t('Rejection reason', 'नाकारण्याचे कारण'),
      confirmLabel: AppLocalizations.of(context).t('Reject', 'नाकारा'),
    );
    if (reason == null || !mounted) {
      return;
    }
    final actor = ref.read(currentUserProvider);
    await runAction(
      context,
      () => ref
          .read(erpRepositoryProvider)
          .rejectDocument(
            documentId: document.id,
            actor: actor,
            reason: reason,
          ),
      success: AppLocalizations.of(
        context,
      ).t('Document rejected.', 'कागदपत्र नाकारले.'),
    );
    if (mounted) {
      _refresh();
    }
  }

  Future<void> _approveVoucher(Voucher voucher) async {
    final actor = ref.read(currentUserProvider);
    final l10n = AppLocalizations.of(context);
    await runAction(
      context,
      () => ref
          .read(erpRepositoryProvider)
          .approveVoucher(voucherId: voucher.id, actor: actor),
      success: l10n.t(
        'Voucher approved and posted.',
        'व्हाउचर मंजूर आणि नोंद झाला.',
      ),
    );
    if (mounted) {
      _refresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final actor = ref.watch(sessionControllerProvider).valueOrNull?.currentUser;
    final documents = ref.watch(
      documentsProvider((type: null, status: DocumentStatus.pendingApproval)),
    );
    final vouchers = ref.watch(
      vouchersProvider((type: null, status: VoucherStatus.pendingApproval)),
    );
    final canApproveVouchers =
        actor?.can(AppPermission.manageApprovals) ?? false;

    return SingleChildScrollView(
      key: const Key('approvals-page'),
      padding: context.pagePadding,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1160),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              PageHeader(
                eyebrow: l10n.t('Controls', 'नियंत्रणे'),
                title: l10n.t('Approvals', 'मंजुरी'),
                subtitle: l10n.t(
                  'Documents and vouchers waiting for review. Approving posts '
                      'stock and double-entry journals atomically.',
                  'पुनरावलोकनाची वाट पाहणारी कागदपत्रे आणि व्हाउचर. मंजूर केल्यावर साठा '
                      'आणि दुहेरी-नोंद जर्नल एकत्र नोंदतात.',
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              AppCard(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: SearchField(
                  controller: _search,
                  hint: l10n.t(
                    'Search by number or party',
                    'क्रमांक किंवा पक्षकाराने शोधा',
                  ),
                  onChanged: (value) =>
                      setState(() => _query = value.trim().toLowerCase()),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              _Section(
                title: l10n.t('Trading documents', 'व्यापारी कागदपत्रे'),
                subtitle: l10n.t(
                  'Purchases, sales and returns submitted for approval.',
                  'मंजुरीसाठी सादर केलेली खरेदी, विक्री आणि परत.',
                ),
                value: documents,
                onRetry: () => ref.invalidate(
                  documentsProvider((
                    type: null,
                    status: DocumentStatus.pendingApproval,
                  )),
                ),
                emptyMessage: l10n.t(
                  'No documents waiting for approval.',
                  'मंजुरीसाठी कागदपत्रे नाहीत.',
                ),
                builder: (rows) {
                  final filtered = rows
                      .where((document) {
                        if (_query.isEmpty) {
                          return true;
                        }
                        return document.displayNumber.toLowerCase().contains(
                              _query,
                            ) ||
                            document.partyName.toLowerCase().contains(_query);
                      })
                      .toList(growable: false);
                  return Column(
                    children: <Widget>[
                      for (var index = 0; index < filtered.length; index++)
                        _DocumentApprovalRow(
                          document: filtered[index],
                          canApprove: _canApproveDoc(
                            actor,
                            filtered[index].type,
                          ),
                          onOpen: () => context.go(
                            AppRoutes.documentDetail(filtered[index].id),
                          ),
                          onApprove: () => _approveDocument(filtered[index]),
                          onReject: () => _rejectDocument(filtered[index]),
                          showDivider: index != filtered.length - 1,
                        ),
                    ],
                  );
                },
              ),
              const SizedBox(height: AppSpacing.lg),
              _Section(
                title: l10n.t('Vouchers', 'व्हाउचर'),
                subtitle: l10n.t(
                  'Receipts, payments and expenses submitted by staff or accountants.',
                  'कर्मचारी किंवा लेखापालांनी सादर केलेले जमा, देयक आणि खर्च.',
                ),
                value: vouchers,
                onRetry: () => ref.invalidate(
                  vouchersProvider((
                    type: null,
                    status: VoucherStatus.pendingApproval,
                  )),
                ),
                emptyMessage: l10n.t(
                  'No vouchers waiting for approval.',
                  'मंजुरीसाठी व्हाउचर नाहीत.',
                ),
                builder: (rows) {
                  final filtered = rows
                      .where((voucher) {
                        if (_query.isEmpty) {
                          return true;
                        }
                        return voucher.displayNumber.toLowerCase().contains(
                              _query,
                            ) ||
                            voucher.partyName.toLowerCase().contains(_query);
                      })
                      .toList(growable: false);
                  if (filtered.isEmpty) {
                    return Padding(
                      padding: const EdgeInsets.all(AppSpacing.xl),
                      child: Text(
                        l10n.t(
                          'No vouchers waiting for approval.',
                          'मंजुरीसाठी व्हाउचर नाहीत.',
                        ),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    );
                  }
                  return Column(
                    children: <Widget>[
                      for (var index = 0; index < filtered.length; index++)
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.lg,
                            vertical: AppSpacing.sm,
                          ),
                          child: Row(
                            children: <Widget>[
                              Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: theme.colorScheme.surfaceContainerLow,
                                  borderRadius: BorderRadius.circular(
                                    AppRadii.sm,
                                  ),
                                  border: Border.all(
                                    color: theme.colorScheme.outlineVariant,
                                  ),
                                ),
                                child: Icon(
                                  filtered[index].type == VoucherType.receipt
                                      ? Icons.call_received_rounded
                                      : filtered[index].type ==
                                            VoucherType.payment
                                      ? Icons.call_made_rounded
                                      : Icons.receipt_outlined,
                                  size: 18,
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                              const SizedBox(width: AppSpacing.md),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Text(
                                      '${filtered[index].displayNumber} · '
                                      '${l10n.voucherTypeLabel(filtered[index].type)}',
                                      style: theme.textTheme.bodyMedium
                                          ?.copyWith(
                                            fontWeight: FontWeight.w700,
                                          ),
                                    ),
                                    Text(
                                      <String>[
                                        if (filtered[index]
                                            .partyName
                                            .isNotEmpty)
                                          filtered[index].partyName,
                                        formatDate(filtered[index].date),
                                        filtered[index].createdByName,
                                      ].join(' · '),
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
                              MoneyText(
                                filtered[index].amountPaise,
                                size: 13.5,
                              ),
                              if (canApproveVouchers) ...<Widget>[
                                const SizedBox(width: AppSpacing.sm),
                                FilledButton(
                                  onPressed: () =>
                                      _approveVoucher(filtered[index]),
                                  child: Text(l10n.t('Approve', 'मंजूर करा')),
                                ),
                              ],
                            ],
                          ),
                        ),
                      if (filtered.isNotEmpty) const Divider(height: 1),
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

class _Section<T> extends StatelessWidget {
  const _Section({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onRetry,
    required this.emptyMessage,
    required this.builder,
  });

  final String title;
  final String subtitle;
  final AsyncValue<List<T>> value;
  final VoidCallback onRetry;
  final String emptyMessage;
  final Widget Function(List<T> rows) builder;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: SectionHeader(title: title, subtitle: subtitle),
          ),
          const Divider(height: 1),
          AsyncPanel<List<T>>(
            value: value,
            onRetry: onRetry,
            builder: (rows) {
              if (rows.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.all(AppSpacing.xl),
                  child: Row(
                    children: <Widget>[
                      Icon(
                        Icons.check_circle_outline_rounded,
                        size: 18,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          emptyMessage,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }
              return builder(rows);
            },
          ),
        ],
      ),
    );
  }
}

class _DocumentApprovalRow extends StatelessWidget {
  const _DocumentApprovalRow({
    required this.document,
    required this.canApprove,
    required this.onOpen,
    required this.onApprove,
    required this.onReject,
    required this.showDivider,
  });

  final TradingDocument document;
  final bool canApprove;
  final VoidCallback onOpen;
  final VoidCallback onApprove;
  final VoidCallback onReject;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Column(
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.sm,
          ),
          child: Row(
            children: <Widget>[
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(AppRadii.sm),
                  border: Border.all(color: theme.colorScheme.outlineVariant),
                ),
                child: Icon(
                  documentIcon(document.type),
                  size: 18,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: InkWell(
                  onTap: onOpen,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        '${document.displayNumber} · '
                        '${l10n.documentTypeLabel(document.type)}',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        <String>[
                          document.partyName,
                          formatDate(document.date),
                          document.createdByName,
                        ].join(' · '),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              MoneyText(document.totalPaise, size: 13.5),
              if (canApprove) ...<Widget>[
                const SizedBox(width: AppSpacing.sm),
                TextButton(
                  onPressed: onReject,
                  style: TextButton.styleFrom(
                    foregroundColor: theme.colorScheme.error,
                  ),
                  child: Text(l10n.t('Reject', 'नाकारा')),
                ),
                FilledButton(
                  onPressed: onApprove,
                  child: Text(l10n.t('Approve', 'मंजूर करा')),
                ),
              ],
            ],
          ),
        ),
        if (showDivider) const Divider(height: 1),
      ],
    );
  }
}
