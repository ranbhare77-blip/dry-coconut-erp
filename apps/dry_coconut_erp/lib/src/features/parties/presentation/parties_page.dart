import 'package:erp_core/erp_core.dart';
import 'package:erp_ui/erp_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/providers/data_providers.dart';
import '../../../core/repository/repository_provider.dart';
import '../../../localization/app_localizations.dart';
import '../../../localization/formatters.dart';
import '../../../localization/labels.dart';
import '../../../widgets/common.dart';
import '../../auth/application/session_controller.dart';
import 'party_editor_dialog.dart';

class PartiesPage extends ConsumerStatefulWidget {
  const PartiesPage({super.key, required this.kind});

  final PartyKind kind;

  @override
  ConsumerState<PartiesPage> createState() => _PartiesPageState();
}

class _PartiesPageState extends ConsumerState<PartiesPage> {
  final _search = TextEditingController();
  String _query = '';
  bool _showInactive = false;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _openEditor({Party? party}) async {
    final result = await showPartyEditor(
      context,
      kind: widget.kind,
      party: party,
    );
    if (result == null || !mounted) {
      return;
    }
    final actor = ref.read(currentUserProvider);
    await runAction(
      context,
      () => ref
          .read(erpRepositoryProvider)
          .saveParty(party: result, actor: actor),
      success: AppLocalizations.of(
        context,
      ).t('Party saved.', 'पक्षकार जतन झाला.'),
    );
    if (mounted) {
      ref.invalidate(partyBalancesProvider(widget.kind));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final kindLabel = l10n.partyKindLabel(widget.kind).toLowerCase();
    final parties = ref.watch(partiesProvider(widget.kind));
    final balances = ref.watch(partyBalancesProvider(widget.kind));
    final balanceById = <String, PartyBalance>{
      for (final balance in balances.valueOrNull ?? const <PartyBalance>[])
        balance.party.id: balance,
    };
    final canManage = ref.watch(canProvider(AppPermission.manageMasters));

    return AsyncPanel<List<Party>>(
      value: parties,
      onRetry: () => ref.invalidate(partiesProvider(widget.kind)),
      builder: (rows) {
        final filtered = rows
            .where((party) {
              if (!_showInactive && !party.isActive) {
                return false;
              }
              if (_query.isEmpty) {
                return true;
              }
              final needle = _query.toLowerCase();
              return party.name.toLowerCase().contains(needle) ||
                  party.code.toLowerCase().contains(needle) ||
                  party.phone.toLowerCase().contains(needle) ||
                  party.gstin.toLowerCase().contains(needle);
            })
            .toList(growable: false);

        return SingleChildScrollView(
          key: Key('${widget.kind.code}-page'),
          padding: context.pagePadding,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1280),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  PageHeader(
                    eyebrow: l10n.t('Masters', 'मास्टर्स'),
                    title: widget.kind == PartyKind.customer
                        ? l10n.navCustomers
                        : l10n.navSuppliers,
                    subtitle: widget.kind == PartyKind.customer
                        ? l10n.t(
                            'Buyers, their GST details, credit terms and outstanding balances.',
                            'खरेदीदार, त्यांचे जीएसटी तपशील, उधारी अटी आणि थकीत शिल्लक.',
                          )
                        : l10n.t(
                            'Vendors, their tax details and what the business owes them.',
                            'विक्रेते, त्यांचे कर तपशील आणि व्यवसायाची देणी.',
                          ),
                    actions: <Widget>[
                      if (canManage)
                        FilledButton.icon(
                          key: Key('add-${widget.kind.code}'),
                          onPressed: () => _openEditor(),
                          icon: const Icon(Icons.add_rounded, size: 18),
                          label: Text(
                            widget.kind == PartyKind.customer
                                ? l10n.t('New customer', 'नवीन ग्राहक')
                                : l10n.t('New supplier', 'नवीन पुरवठादार'),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  AppCard(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Row(
                      children: <Widget>[
                        Expanded(
                          child: SearchField(
                            controller: _search,
                            hint: l10n.t(
                              'Search $kindLabel by name, code, phone or GSTIN',
                              'नाव, कोड, फोन किंवा जीएसटीआयएनने $kindLabel शोधा',
                            ),
                            onChanged: (value) =>
                                setState(() => _query = value.trim()),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        FilterChip(
                          label: Text(l10n.t('Inactive', 'निष्क्रिय')),
                          selected: _showInactive,
                          onSelected: (value) =>
                              setState(() => _showInactive = value),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  AppCard(
                    padding: EdgeInsets.zero,
                    child: filtered.isEmpty
                        ? EmptyState(
                            icon: widget.kind == PartyKind.customer
                                ? Icons.people_alt_outlined
                                : Icons.local_shipping_outlined,
                            title: l10n.t(
                              'No ${kindLabel}s yet',
                              'अजून $kindLabel नाहीत',
                            ),
                            message: l10n.t(
                              'Add the first ${kindLabel} to start recording invoices and payments.',
                              'इनव्हॉइस आणि देयके नोंदवण्यासाठी पहिला $kindLabel जोडा.',
                            ),
                            action: canManage
                                ? FilledButton.icon(
                                    onPressed: () => _openEditor(),
                                    icon: const Icon(
                                      Icons.add_rounded,
                                      size: 18,
                                    ),
                                    label: Text(
                                      l10n.t(
                                        'Add $kindLabel',
                                        '$kindLabel जोडा',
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
                                _PartyRow(
                                  party: filtered[index],
                                  balance: balanceById[filtered[index].id],
                                  onEdit: canManage
                                      ? () =>
                                            _openEditor(party: filtered[index])
                                      : null,
                                  onLedger: () => context.go(
                                    '/reports/party-ledger/${filtered[index].id}',
                                  ),
                                  showDivider: index != filtered.length - 1,
                                ),
                            ],
                          ),
                  ),
                  if (!balances.hasValue && balances.isLoading)
                    const Padding(
                      padding: EdgeInsets.only(top: AppSpacing.md),
                      child: LinearProgressIndicator(minHeight: 2),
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

class _PartyRow extends StatelessWidget {
  const _PartyRow({
    required this.party,
    required this.balance,
    required this.onEdit,
    required this.onLedger,
    required this.showDivider,
  });

  final Party party;
  final PartyBalance? balance;
  final VoidCallback? onEdit;
  final VoidCallback onLedger;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final isCustomer = party.kind == PartyKind.customer;
    final amountPaise = balance == null
        ? 0
        : isCustomer
        ? balance!.receivablePaise
        : balance!.payablePaise;

    return Column(
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth >= 760;
              final identity = Row(
                children: <Widget>[
                  CircleAvatar(
                    radius: 20,
                    backgroundColor: theme.colorScheme.primaryContainer,
                    child: Text(
                      party.name.isEmpty ? '?' : party.name[0].toUpperCase(),
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: theme.colorScheme.primary,
                        fontWeight: FontWeight.w800,
                      ),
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
                                party.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            if (!party.isActive) ...<Widget>[
                              const SizedBox(width: AppSpacing.sm),
                              AppBadge(
                                label: l10n.t('Inactive', 'निष्क्रिय'),
                                tone: AppBadgeTone.neutral,
                              ),
                            ],
                          ],
                        ),
                        Text(
                          <String>[
                            party.code,
                            if (party.phone.isNotEmpty) party.phone,
                            if (party.gstin.isNotEmpty) party.gstin,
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
              final trailing = Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: <Widget>[
                      Text(
                        isCustomer
                            ? l10n.t('Receivable', 'येणे')
                            : l10n.t('Payable', 'देणे'),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      MoneyText(
                        amountPaise,
                        color: amountPaise == 0
                            ? theme.colorScheme.onSurfaceVariant
                            : isCustomer
                            ? AppColors.success
                            : AppColors.warning,
                      ),
                    ],
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  IconButton(
                    tooltip: l10n.t('Ledger', 'खतावणी'),
                    onPressed: onLedger,
                    icon: const Icon(Icons.menu_book_outlined, size: 19),
                  ),
                  if (onEdit != null)
                    IconButton(
                      tooltip: l10n.t('Edit', 'संपादित करा'),
                      onPressed: onEdit,
                      icon: const Icon(Icons.edit_outlined, size: 19),
                    ),
                ],
              );

              if (!wide) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    identity,
                    const SizedBox(height: AppSpacing.sm),
                    Align(alignment: Alignment.centerRight, child: trailing),
                  ],
                );
              }
              return Row(
                children: <Widget>[
                  Expanded(child: identity),
                  trailing,
                ],
              );
            },
          ),
        ),
        if (showDivider) const Divider(height: 1),
      ],
    );
  }
}

String formatPartyBalance(PartyBalance balance) {
  final amount = balance.netPaise;
  return formatMoney(amount.abs());
}
