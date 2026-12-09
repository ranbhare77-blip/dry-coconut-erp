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

class AccountsPage extends ConsumerWidget {
  const AccountsPage({super.key});

  Future<void> _openEditor(
    BuildContext context,
    WidgetRef ref, {
    Account? account,
  }) async {
    final result = await showDialog<_AccountResult>(
      context: context,
      barrierDismissible: false,
      builder: (context) => _AccountDialog(account: account),
    );
    if (result == null || !context.mounted) {
      return;
    }
    final actor = ref.read(currentUserProvider);
    await runAction(
      context,
      () => ref
          .read(erpRepositoryProvider)
          .saveAccount(
            account: result.account,
            actor: actor,
            openingBalancePaise: result.openingBalancePaise,
            isTreasury: result.account.isTreasury,
          ),
      success: AppLocalizations.of(
        context,
      ).t('Account saved.', 'खाते जतन झाले.'),
    );
    if (context.mounted) {
      ref.invalidate(accountsProvider(true));
      refreshReports(ref);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final accounts = ref.watch(accountsProvider(true));
    final canManage = ref.watch(canProvider(AppPermission.manageTreasury));

    return SingleChildScrollView(
      key: const Key('accounts-page'),
      padding: context.pagePadding,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1200),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              PageHeader(
                eyebrow: l10n.t('Finance', 'वित्त'),
                title: l10n.t('Chart of accounts', 'खाते यादी'),
                subtitle: l10n.t(
                  'System accounts drive automatic posting. Cash and bank '
                      'accounts marked as treasury are used by vouchers.',
                  'प्रणाली खाती स्वयंचलित नोंदी चालवतात. तिजोरी म्हणून चिन्हांकित '
                      'रोख आणि बँक खाती व्हाउचरमध्ये वापरली जातात.',
                ),
                actions: <Widget>[
                  if (canManage)
                    FilledButton.icon(
                      key: const Key('account-new'),
                      onPressed: () => _openEditor(context, ref),
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: Text(l10n.t('New account', 'नवीन खाते')),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.xl),
              AsyncPanel<List<Account>>(
                value: accounts,
                onRetry: () => ref.invalidate(accountsProvider(true)),
                builder: (rows) {
                  final grouped = <AccountType, List<Account>>{};
                  for (final account in rows) {
                    grouped
                        .putIfAbsent(account.type, () => <Account>[])
                        .add(account);
                  }
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      for (final type in AccountType.values)
                        if (grouped[type] != null) ...<Widget>[
                          AppCard(
                            padding: EdgeInsets.zero,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: <Widget>[
                                Padding(
                                  padding: const EdgeInsets.fromLTRB(
                                    AppSpacing.xl,
                                    AppSpacing.lg,
                                    AppSpacing.xl,
                                    AppSpacing.sm,
                                  ),
                                  child: Row(
                                    children: <Widget>[
                                      Expanded(
                                        child: SectionHeader(
                                          dense: true,
                                          title: l10n.accountTypeLabel(type),
                                          subtitle: l10n.t(
                                            '${grouped[type]!.length} accounts',
                                            '${grouped[type]!.length} खाती',
                                          ),
                                        ),
                                      ),
                                      if (canManage)
                                        TextButton.icon(
                                          onPressed: () => _openEditor(
                                            context,
                                            ref,
                                            account: Account(
                                              id: '',
                                              code: '',
                                              name: '',
                                              type: type,
                                              isSystem: false,
                                              isTreasury: false,
                                              isActive: true,
                                              createdAt: DateTime.now(),
                                              updatedAt: DateTime.now(),
                                            ),
                                          ),
                                          icon: const Icon(
                                            Icons.add_rounded,
                                            size: 16,
                                          ),
                                          label: Text(l10n.t('Add', 'जोडा')),
                                        ),
                                    ],
                                  ),
                                ),
                                const Divider(height: 1),
                                for (
                                  var index = 0;
                                  index < grouped[type]!.length;
                                  index++
                                ) ...<Widget>[
                                  _AccountRow(
                                    account: grouped[type]![index],
                                    onTap: () => context.go(
                                      AppRoutes.accountLedger(
                                        grouped[type]![index].id,
                                      ),
                                    ),
                                    onEdit:
                                        canManage &&
                                            !grouped[type]![index].isSystem
                                        ? () => _openEditor(
                                            context,
                                            ref,
                                            account: grouped[type]![index],
                                          )
                                        : null,
                                  ),
                                  if (index != grouped[type]!.length - 1)
                                    const Divider(height: 1),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(height: AppSpacing.lg),
                        ],
                      AppCard(
                        color: theme.colorScheme.surfaceContainerLow,
                        child: Row(
                          children: <Widget>[
                            Icon(
                              Icons.info_outline_rounded,
                              size: 18,
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: Text(
                                l10n.t(
                                  'System accounts cannot be edited or deleted. '
                                      'Every posting is immutable; correct mistakes '
                                      'with a manual journal.',
                                  'प्रणाली खाती संपादित किंवा हटवता येत नाहीत. प्रत्येक '
                                      'नोंद अपरिवर्तनीय आहे; चुका मॅन्युअल जर्नलने दुरुस्त करा.',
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

class _AccountRow extends StatelessWidget {
  const _AccountRow({required this.account, required this.onTap, this.onEdit});

  final Account account;
  final VoidCallback onTap;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.xl,
          vertical: AppSpacing.md,
        ),
        child: Row(
          children: <Widget>[
            Container(
              width: 46,
              padding: const EdgeInsets.symmetric(vertical: 6),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(AppRadii.sm),
                border: Border.all(color: theme.colorScheme.outlineVariant),
              ),
              child: Text(
                account.code,
                textAlign: TextAlign.center,
                style: AppTypography.style(
                  size: 11,
                  weight: FontWeight.w800,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    account.name,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    l10n.accountTypeLabel(account.type),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            Wrap(
              spacing: AppSpacing.xs,
              children: <Widget>[
                if (account.isTreasury)
                  AppBadge(
                    label: l10n.t('Treasury', 'तिजोरी'),
                    tone: AppBadgeTone.info,
                  ),
                if (account.isSystem)
                  AppBadge(
                    label: l10n.t('System', 'प्रणाली'),
                    tone: AppBadgeTone.neutral,
                  ),
                if (!account.isActive)
                  AppBadge(
                    label: l10n.t('Inactive', 'निष्क्रिय'),
                    tone: AppBadgeTone.warning,
                  ),
              ],
            ),
            if (onEdit != null)
              IconButton(
                tooltip: l10n.t('Edit account', 'खाते संपादित करा'),
                onPressed: onEdit,
                icon: const Icon(Icons.edit_outlined, size: 18),
              ),
            Icon(
              Icons.chevron_right_rounded,
              size: 20,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }
}

/// An account plus the opening balance entered during creation only.
final class _AccountResult {
  const _AccountResult({
    required this.account,
    required this.openingBalancePaise,
  });

  final Account account;
  final int openingBalancePaise;
}

class _AccountDialog extends StatefulWidget {
  const _AccountDialog({this.account});

  final Account? account;

  @override
  State<_AccountDialog> createState() => _AccountDialogState();
}

class _AccountDialogState extends State<_AccountDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _opening;
  late AccountType _type;
  late bool _treasury;
  late bool _active;

  @override
  void initState() {
    super.initState();
    final account = widget.account;
    _name = TextEditingController(text: account?.name ?? '');
    _opening = TextEditingController();
    _type = account?.type ?? AccountType.expense;
    _treasury = account?.isTreasury ?? false;
    _active = account?.isActive ?? true;
  }

  @override
  void dispose() {
    _name.dispose();
    _opening.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final existing = widget.account;
    final creating = existing == null || existing.id.isEmpty;
    return AlertDialog(
      title: Text(
        creating
            ? l10n.t('New account', 'नवीन खाते')
            : l10n.t('Edit account', 'खाते संपादित करा'),
      ),
      content: SizedBox(
        width: 520,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                TextFormField(
                  key: const Key('account-name'),
                  controller: _name,
                  decoration: InputDecoration(
                    labelText: l10n.t('Account name *', 'खात्याचे नाव *'),
                  ),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? l10n.t('Enter a name.', 'नाव प्रविष्ट करा.')
                      : null,
                ),
                const SizedBox(height: AppSpacing.md),
                DropdownButtonFormField<AccountType>(
                  initialValue: _type,
                  decoration: InputDecoration(
                    labelText: l10n.t('Account type', 'खाते प्रकार'),
                  ),
                  items: <DropdownMenuItem<AccountType>>[
                    for (final type in AccountType.values)
                      DropdownMenuItem<AccountType>(
                        value: type,
                        child: Text(l10n.accountTypeLabel(type)),
                      ),
                  ],
                  onChanged: (value) => setState(() {
                    _type = value ?? _type;
                    if (_type != AccountType.asset) {
                      _treasury = false;
                    }
                  }),
                ),
                if (creating) ...<Widget>[
                  const SizedBox(height: AppSpacing.md),
                  TextFormField(
                    controller: _opening,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(
                      labelText: l10n.t(
                        'Opening balance (₹)',
                        'प्रारंभिक शिल्लक (₹)',
                      ),
                      helperText: l10n.t(
                        'Optional. Posts against Opening Balance Equity.',
                        'ऐच्छिक. प्रारंभिक शिल्लक भांडवलाशी नोंदते.',
                      ),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return null;
                      }
                      return tryParseMoneyPaise(value) == null
                          ? l10n.t('Invalid amount', 'अवैध रक्कम')
                          : null;
                    },
                  ),
                ],
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _treasury,
                  onChanged: _type == AccountType.asset
                      ? (value) => setState(() => _treasury = value)
                      : null,
                  title: Text(
                    l10n.t('Cash or bank account', 'रोख किंवा बँक खाते'),
                  ),
                  subtitle: Text(
                    l10n.t(
                      'Treasury accounts can be selected on receipts and payments.',
                      'तिजोरी खाती जमा आणि देयकांमध्ये निवडता येतात.',
                    ),
                  ),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _active,
                  onChanged: (value) => setState(() => _active = value),
                  title: Text(l10n.t('Active', 'सक्रिय')),
                  subtitle: Text(
                    l10n.t(
                      'Inactive accounts cannot be selected in new entries.',
                      'निष्क्रिय खाती नवीन नोंदींमध्ये निवडता येत नाहीत.',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.commonCancel),
        ),
        FilledButton.icon(
          key: const Key('account-save'),
          onPressed: () {
            if (!_formKey.currentState!.validate()) {
              return;
            }
            Navigator.of(context).pop(
              _AccountResult(
                account: Account(
                  id: existing?.id ?? '',
                  code: existing?.code ?? '',
                  name: _name.text.trim(),
                  type: _type,
                  isSystem: existing?.isSystem ?? false,
                  isTreasury: _treasury,
                  isActive: _active,
                  createdAt: existing?.createdAt ?? DateTime.now(),
                  updatedAt: DateTime.now(),
                ),
                openingBalancePaise: creating
                    ? (tryParseMoneyPaise(_opening.text) ?? 0)
                    : 0,
              ),
            );
          },
          icon: const Icon(Icons.save_outlined, size: 18),
          label: Text(l10n.t('Save account', 'खाते जतन करा')),
        ),
      ],
    );
  }
}
