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
import 'document_editor_dialog.dart';

/// List and create one trading document flow.
class DocumentsPage extends ConsumerStatefulWidget {
  const DocumentsPage({super.key, required this.type});

  final DocumentType type;

  @override
  ConsumerState<DocumentsPage> createState() => _DocumentsPageState();
}

class _DocumentsPageState extends ConsumerState<DocumentsPage> {
  final _search = TextEditingController();
  DocumentStatus? _status;
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _openEditor() async {
    final saved = await showDocumentEditor(context, type: widget.type);
    if (saved == true && mounted) {
      ref.invalidate(documentsProvider((type: widget.type, status: _status)));
      ref.invalidate(dashboardProvider);
      ref.invalidate(pendingApprovalProvider);
      ref.invalidate(stockProvider(null));
      ref.invalidate(partyBalancesProvider(null));
      ref.invalidate(outstandingProvider(PartyKind.customer));
      ref.invalidate(outstandingProvider(PartyKind.supplier));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final typeLabel = l10n.documentTypeLabel(widget.type);
    final documents = ref.watch(
      documentsProvider((type: widget.type, status: _status)),
    );
    final canCreate = ref.watch(
      canProvider(
        widget.type.isPurchase
            ? AppPermission.createPurchase
            : AppPermission.createSales,
      ),
    );

    return AsyncPanel<List<TradingDocument>>(
      value: documents,
      onRetry: () => ref.invalidate(
        documentsProvider((type: widget.type, status: _status)),
      ),
      builder: (rows) {
        final filtered = rows
            .where((document) {
              if (_query.isEmpty) {
                return true;
              }
              final needle = _query.toLowerCase();
              return document.displayNumber.toLowerCase().contains(needle) ||
                  document.partyName.toLowerCase().contains(needle) ||
                  document.referenceNumber.toLowerCase().contains(needle);
            })
            .toList(growable: false);

        return SingleChildScrollView(
          key: Key('${widget.type.code}-page'),
          padding: context.pagePadding,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1280),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  PageHeader(
                    eyebrow: l10n.t('Trading', 'व्यापार'),
                    title: typeLabel,
                    subtitle: switch (widget.type) {
                      DocumentType.purchase => l10n.t(
                        'Supplier invoices, GST and stock inward entries. '
                            'Documents post only after approval.',
                        'पुरवठादार बीजके, जीएसटी आणि साठा आवक नोंदी. मंजुरीनंतरच नोंद होते.',
                      ),
                      DocumentType.purchaseReturn => l10n.t(
                        'Return goods to a supplier against an approved purchase invoice.',
                        'मंजूर खरेदी बीजकाविरुद्ध पुरवठादाराकडे माल परत करा.',
                      ),
                      DocumentType.sale => l10n.t(
                        'Customer invoices, GST and stock outward entries. '
                            'Documents post only after approval.',
                        'ग्राहक बीजके, जीएसटी आणि साठा जावक नोंदी. मंजुरीनंतरच नोंद होते.',
                      ),
                      DocumentType.saleReturn => l10n.t(
                        'Receive goods back from a customer against an approved sale invoice.',
                        'मंजूर विक्री बीजकाविरुद्ध ग्राहकाकडून माल परत घ्या.',
                      ),
                    },
                    actions: <Widget>[
                      OutlinedButton.icon(
                        onPressed: () => context.go(
                          widget.type.isPurchase
                              ? AppRoutes.purchaseReturns
                              : AppRoutes.saleReturns,
                        ),
                        icon: const Icon(
                          Icons.assignment_return_outlined,
                          size: 18,
                        ),
                        label: Text(
                          widget.type.isPurchase
                              ? l10n.documentTypeLabel(
                                  DocumentType.purchaseReturn,
                                )
                              : l10n.documentTypeLabel(DocumentType.saleReturn),
                        ),
                      ),
                      if (canCreate)
                        FilledButton.icon(
                          key: Key('add-${widget.type.code}'),
                          onPressed: _openEditor,
                          icon: const Icon(Icons.add_rounded, size: 18),
                          label: Text(
                            l10n.t('New $typeLabel', 'नवीन $typeLabel'),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  AppCard(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        SearchField(
                          controller: _search,
                          hint: l10n.t(
                            'Search by number, party or reference',
                            'क्रमांक, पक्षकार किंवा संदर्भाने शोधा',
                          ),
                          onChanged: (value) =>
                              setState(() => _query = value.trim()),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Wrap(
                          spacing: AppSpacing.sm,
                          runSpacing: AppSpacing.sm,
                          children: <Widget>[
                            _StatusChip(
                              label: l10n.commonAll,
                              selected: _status == null,
                              onTap: () => setState(() => _status = null),
                            ),
                            for (final status in DocumentStatus.values)
                              _StatusChip(
                                label: l10n.documentStatusLabel(status),
                                selected: _status == status,
                                onTap: () => setState(() => _status = status),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  AppCard(
                    padding: EdgeInsets.zero,
                    child: filtered.isEmpty
                        ? EmptyState(
                            icon: documentIcon(widget.type),
                            title: l10n.t(
                              'No $typeLabel documents',
                              '$typeLabel कागदपत्रे नाहीत',
                            ),
                            message: l10n.t(
                              'Create the first $typeLabel to begin posting stock and accounts.',
                              'साठा आणि हिशोब सुरू करण्यासाठी पहिले $typeLabel तयार करा.',
                            ),
                            action: canCreate
                                ? FilledButton.icon(
                                    onPressed: _openEditor,
                                    icon: const Icon(
                                      Icons.add_rounded,
                                      size: 18,
                                    ),
                                    label: Text(
                                      l10n.t(
                                        'New $typeLabel',
                                        'नवीन $typeLabel',
                                      ),
                                    ),
                                  )
                                : null,
                          )
                        : Column(
                            children: <Widget>[
                              for (
                                var index = 0;
                                index < filtered.length;
                                index++
                              )
                                _DocumentRow(
                                  document: filtered[index],
                                  onTap: () => context.go(
                                    AppRoutes.documentDetail(
                                      filtered[index].id,
                                    ),
                                  ),
                                  showDivider: index != filtered.length - 1,
                                ),
                            ],
                          ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({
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
    return FilterChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      showCheckmark: false,
      selectedColor: theme.colorScheme.primaryContainer,
      labelStyle: theme.textTheme.bodySmall?.copyWith(
        fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
        color: selected
            ? theme.colorScheme.primary
            : theme.colorScheme.onSurfaceVariant,
      ),
    );
  }
}

class _DocumentRow extends StatelessWidget {
  const _DocumentRow({
    required this.document,
    required this.onTap,
    required this.showDivider,
  });

  final TradingDocument document;
  final VoidCallback onTap;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final status = document.status;
    final outstanding = document.totalPaise - document.allocatedPaise;

    return Column(
      children: <Widget>[
        InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.md,
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final wide = constraints.maxWidth >= 760;
                final identity = Row(
                  children: <Widget>[
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(AppRadii.md),
                        border: Border.all(
                          color: theme.colorScheme.outlineVariant,
                        ),
                      ),
                      child: Icon(
                        documentIcon(document.type),
                        size: 19,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Row(
                            children: <Widget>[
                              Flexible(
                                child: Text(
                                  document.displayNumber,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.titleSmall,
                                ),
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              AppBadge(
                                label: l10n.documentStatusLabel(status),
                                tone: documentTone(status),
                              ),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            <String>[
                              document.partyName,
                              formatDate(document.date),
                              if (document.referenceNumber.isNotEmpty)
                                document.referenceNumber,
                            ].join(' · '),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                );

                final amounts = Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: <Widget>[
                    MoneyText(document.totalPaise, size: 15),
                    const SizedBox(height: 2),
                    Text(
                      status == DocumentStatus.approved && outstanding > 0
                          ? l10n.t(
                              '${formatMoney(outstanding)} outstanding',
                              '${formatMoney(outstanding)} बाकी',
                            )
                          : document.warehouseName,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color:
                            status == DocumentStatus.approved && outstanding > 0
                            ? AppColors.warning
                            : theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                );

                if (!wide) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      identity,
                      const SizedBox(height: AppSpacing.sm),
                      Align(alignment: Alignment.centerRight, child: amounts),
                    ],
                  );
                }
                return Row(
                  children: <Widget>[
                    Expanded(child: identity),
                    const SizedBox(width: AppSpacing.md),
                    amounts,
                    const SizedBox(width: AppSpacing.sm),
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 20,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ],
                );
              },
            ),
          ),
        ),
        if (showDivider) const Divider(height: 1),
      ],
    );
  }
}
