import 'package:erp_core/erp_core.dart';
import 'package:erp_ui/erp_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/data_providers.dart';
import '../../../core/repository/repository_provider.dart';
import '../../../localization/app_localizations.dart';
import '../../../localization/formatters.dart';
import '../../../localization/labels.dart';
import '../../../widgets/common.dart';
import '../../auth/application/session_controller.dart';

class UsersPage extends ConsumerWidget {
  const UsersPage({super.key});

  Future<void> _addUser(BuildContext context, WidgetRef ref) async {
    final result = await showDialog<_UserDraft>(
      context: context,
      barrierDismissible: false,
      builder: (context) => const _UserDialog(),
    );
    if (result == null || !context.mounted) {
      return;
    }
    final actor = ref.read(currentUserProvider);
    final l10n = AppLocalizations.of(context);
    await runAction(
      context,
      () => ref
          .read(erpRepositoryProvider)
          .addUser(
            name: result.name,
            role: result.role,
            pin: result.pin,
            actor: actor,
          ),
      success: l10n.t('User created.', 'वापरकर्ता तयार झाला.'),
    );
    if (context.mounted) {
      ref.invalidate(usersProvider);
      await ref.read(sessionControllerProvider.notifier).refreshUsers();
    }
  }

  Future<void> _editUser(
    BuildContext context,
    WidgetRef ref,
    AppUser user,
  ) async {
    final result = await showDialog<_UserEdit>(
      context: context,
      barrierDismissible: false,
      builder: (context) => _EditUserDialog(user: user),
    );
    if (result == null || !context.mounted) {
      return;
    }
    final actor = ref.read(currentUserProvider);
    await runAction(
      context,
      () => ref
          .read(erpRepositoryProvider)
          .updateUser(
            userId: user.id,
            role: result.role,
            isActive: result.isActive,
            actor: actor,
          ),
      success: AppLocalizations.of(
        context,
      ).t('User updated.', 'वापरकर्ता अद्ययावत झाला.'),
    );
    if (context.mounted) {
      ref.invalidate(usersProvider);
      await ref.read(sessionControllerProvider.notifier).refreshUsers();
    }
  }

  Future<void> _resetPin(
    BuildContext context,
    WidgetRef ref,
    AppUser user,
  ) async {
    final pin = await promptTextDialog(
      context,
      title: AppLocalizations.of(
        context,
      ).t('Reset PIN for ${user.name}', '${user.name} साठी पिन रीसेट करा'),
      label: AppLocalizations.of(
        context,
      ).t('New 4–8 digit PIN', 'नवीन ४–८ अंकी पिन'),
      maxLines: 1,
      confirmLabel: AppLocalizations.of(
        context,
      ).t('Reset PIN', 'पिन रीसेट करा'),
    );
    if (pin == null || !context.mounted) {
      return;
    }
    if (!RegExp(r'^\d{4,8}$').hasMatch(pin)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppLocalizations.of(
              context,
            ).t('Enter a 4–8 digit PIN.', '४–८ अंकी पिन प्रविष्ट करा.'),
          ),
        ),
      );
      return;
    }
    final actor = ref.read(currentUserProvider);
    await runAction(
      context,
      () => ref
          .read(erpRepositoryProvider)
          .resetPin(userId: user.id, pin: pin, actor: actor),
      success: AppLocalizations.of(context).t('PIN reset.', 'पिन रीसेट झाला.'),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final users = ref.watch(usersProvider);
    final canManage = ref.watch(canProvider(AppPermission.manageUsers));
    final current = ref
        .watch(sessionControllerProvider)
        .valueOrNull
        ?.currentUser;

    return SingleChildScrollView(
      key: const Key('users-page'),
      padding: context.pagePadding,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1000),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              PageHeader(
                eyebrow: l10n.t('Access control', 'प्रवेश नियंत्रण'),
                title: l10n.t('Users & roles', 'वापरकर्ते आणि भूमिका'),
                subtitle: l10n.t(
                  'Owner, accountant and staff roles carry different permissions. '
                      'Every financial write is checked against the signed-in role.',
                  'मालक, लेखापाल आणि कर्मचारी भूमिकांना वेगवेगळ्या परवानग्या आहेत. '
                      'प्रत्येक आर्थिक नोंद साइन-इन भूमिकेशी तपासली जाते.',
                ),
                actions: <Widget>[
                  if (canManage)
                    FilledButton.icon(
                      key: const Key('user-new'),
                      onPressed: () => _addUser(context, ref),
                      icon: const Icon(
                        Icons.person_add_alt_1_rounded,
                        size: 18,
                      ),
                      label: Text(l10n.t('Add user', 'वापरकर्ता जोडा')),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.xl),
              AsyncPanel<List<AppUser>>(
                value: users,
                onRetry: () => ref.invalidate(usersProvider),
                builder: (rows) {
                  return AppCard(
                    padding: EdgeInsets.zero,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        Padding(
                          padding: const EdgeInsets.all(AppSpacing.xl),
                          child: SectionHeader(
                            title: l10n.t(
                              'Workspace users',
                              'कार्यक्षेत्र वापरकर्ते',
                            ),
                            subtitle: l10n.t(
                              '${rows.length} users · PIN sign-in only',
                              '${rows.length} वापरकर्ते · फक्त पिन साइन-इन',
                            ),
                          ),
                        ),
                        const Divider(height: 1),
                        for (
                          var index = 0;
                          index < rows.length;
                          index++
                        ) ...<Widget>[
                          _UserRow(
                            user: rows[index],
                            isSelf: rows[index].id == current?.id,
                            canManage: canManage,
                            onEdit: () => _editUser(context, ref, rows[index]),
                            onResetPin: () =>
                                _resetPin(context, ref, rows[index]),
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
                      Icons.shield_outlined,
                      size: 18,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        l10n.t(
                          'PINs are stored as salted PBKDF2 hashes. Five wrong '
                              'attempts lock a user for two minutes. Owners can '
                              'reset a PIN without seeing the old one.',
                          'पिन साल्टेड पीबीकेडीएफ२ हॅश म्हणून साठवले जातात. पाच चुकीच्या '
                              'प्रयत्नांनंतर वापरकर्ता दोन मिनिटांसाठी लॉक होतो. मालक जुना '
                              'पिन न पाहता नवीन सेट करू शकतो.',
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

class _UserRow extends StatelessWidget {
  const _UserRow({
    required this.user,
    required this.isSelf,
    required this.canManage,
    required this.onEdit,
    required this.onResetPin,
  });

  final AppUser user;
  final bool isSelf;
  final bool canManage;
  final VoidCallback onEdit;
  final VoidCallback onResetPin;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xl,
        vertical: AppSpacing.md,
      ),
      child: Row(
        children: <Widget>[
          CircleAvatar(
            radius: 22,
            backgroundColor: theme.colorScheme.primaryContainer,
            child: Text(
              user.initials,
              style: AppTypography.style(
                size: 14,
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
                Row(
                  children: <Widget>[
                    Flexible(
                      child: Text(
                        user.name,
                        style: theme.textTheme.titleSmall,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (isSelf) ...<Widget>[
                      const SizedBox(width: AppSpacing.sm),
                      AppBadge(
                        label: l10n.t('You', 'तुम्ही'),
                        tone: AppBadgeTone.info,
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  <String>[
                    l10n.roleLabel(user.role),
                    if (user.lastLoginAt != null)
                      l10n.t(
                        'Last sign-in ${formatDateTime(user.lastLoginAt!)}',
                        'शेवटचे साइन-इन ${formatDateTime(user.lastLoginAt!)}',
                      ),
                  ].join(' · '),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          AppBadge(
            label: user.isActive
                ? l10n.t('Active', 'सक्रिय')
                : l10n.t('Disabled', 'निष्क्रिय'),
            tone: user.isActive ? AppBadgeTone.success : AppBadgeTone.neutral,
          ),
          if (canManage) ...<Widget>[
            const SizedBox(width: AppSpacing.xs),
            IconButton(
              tooltip: l10n.t('Edit user', 'वापरकर्ता संपादित करा'),
              onPressed: onEdit,
              icon: const Icon(Icons.edit_outlined, size: 18),
            ),
            IconButton(
              tooltip: l10n.t('Reset PIN', 'पिन रीसेट करा'),
              onPressed: onResetPin,
              icon: const Icon(Icons.key_outlined, size: 18),
            ),
          ],
        ],
      ),
    );
  }
}

final class _UserDraft {
  const _UserDraft({required this.name, required this.role, required this.pin});

  final String name;
  final AppRole role;
  final String pin;
}

final class _UserEdit {
  const _UserEdit({required this.role, required this.isActive});

  final AppRole role;
  final bool isActive;
}

class _UserDialog extends StatefulWidget {
  const _UserDialog();

  @override
  State<_UserDialog> createState() => _UserDialogState();
}

class _UserDialogState extends State<_UserDialog> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _pin = TextEditingController();
  final _confirm = TextEditingController();
  AppRole _role = AppRole.staff;

  @override
  void dispose() {
    _name.dispose();
    _pin.dispose();
    _confirm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(l10n.t('Add user', 'वापरकर्ता जोडा')),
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
                  key: const Key('user-name'),
                  controller: _name,
                  decoration: InputDecoration(
                    labelText: l10n.t('Full name *', 'पूर्ण नाव *'),
                  ),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? l10n.t('Enter a name.', 'नाव प्रविष्ट करा.')
                      : null,
                ),
                const SizedBox(height: AppSpacing.md),
                DropdownButtonFormField<AppRole>(
                  initialValue: _role,
                  decoration: InputDecoration(
                    labelText: l10n.t('Role', 'भूमिका'),
                  ),
                  items: <DropdownMenuItem<AppRole>>[
                    for (final role in AppRole.values)
                      DropdownMenuItem<AppRole>(
                        value: role,
                        child: Text(l10n.roleLabel(role)),
                      ),
                  ],
                  onChanged: (value) =>
                      setState(() => _role = value ?? AppRole.staff),
                ),
                const SizedBox(height: AppSpacing.md),
                TextFormField(
                  key: const Key('user-pin'),
                  controller: _pin,
                  obscureText: true,
                  keyboardType: TextInputType.number,
                  maxLength: 8,
                  decoration: InputDecoration(
                    labelText: l10n.t('PIN *', 'पिन *'),
                    counterText: '',
                  ),
                  validator: (value) => value == null || value.isEmpty
                      ? l10n.t(
                          'Enter a 4–8 digit PIN.',
                          '४–८ अंकी पिन प्रविष्ट करा.',
                        )
                      : !RegExp(r'^\d{4,8}$').hasMatch(value)
                      ? l10n.t(
                          'Enter a 4–8 digit PIN.',
                          '४–८ अंकी पिन प्रविष्ट करा.',
                        )
                      : null,
                ),
                const SizedBox(height: AppSpacing.sm),
                TextFormField(
                  controller: _confirm,
                  obscureText: true,
                  keyboardType: TextInputType.number,
                  maxLength: 8,
                  decoration: InputDecoration(
                    labelText: l10n.t('Confirm PIN *', 'पिनची पुष्टी *'),
                    counterText: '',
                  ),
                  validator: (value) => value != _pin.text
                      ? l10n.t('PINs do not match.', 'पिन जुळत नाहीत.')
                      : null,
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  l10n.t(
                    'Staff can create purchases and sales but cannot approve them. '
                        'Accountants post vouchers and journals. Owners manage users '
                        'and approvals.',
                    'कर्मचारी खरेदी आणि विक्री तयार करू शकतात पण मंजूर करू शकत नाहीत. '
                        'लेखापाल व्हाउचर आणि जर्नल नोंदवतात. मालक वापरकर्ते आणि मंजुरी '
                        'सांभाळतात.',
                  ),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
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
          key: const Key('user-save'),
          onPressed: () {
            if (!_formKey.currentState!.validate()) {
              return;
            }
            Navigator.of(context).pop(
              _UserDraft(name: _name.text.trim(), role: _role, pin: _pin.text),
            );
          },
          icon: const Icon(Icons.person_add_alt_1_rounded, size: 18),
          label: Text(l10n.t('Create user', 'वापरकर्ता तयार करा')),
        ),
      ],
    );
  }
}

class _EditUserDialog extends StatefulWidget {
  const _EditUserDialog({required this.user});

  final AppUser user;

  @override
  State<_EditUserDialog> createState() => _EditUserDialogState();
}

class _EditUserDialogState extends State<_EditUserDialog> {
  late AppRole _role;
  late bool _active;

  @override
  void initState() {
    super.initState();
    _role = widget.user.role;
    _active = widget.user.isActive;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(widget.user.name),
      content: SizedBox(
        width: 460,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            DropdownButtonFormField<AppRole>(
              initialValue: _role,
              decoration: InputDecoration(labelText: l10n.t('Role', 'भूमिका')),
              items: <DropdownMenuItem<AppRole>>[
                for (final role in AppRole.values)
                  DropdownMenuItem<AppRole>(
                    value: role,
                    child: Text(l10n.roleLabel(role)),
                  ),
              ],
              onChanged: (value) => setState(() => _role = value ?? _role),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: _active,
              onChanged: (value) => setState(() => _active = value),
              title: Text(l10n.t('Account active', 'खाते सक्रिय')),
              subtitle: Text(
                l10n.t(
                  'Disabled users cannot sign in. At least one active owner must remain.',
                  'निष्क्रिय वापरकर्ते साइन इन करू शकत नाहीत. किमान एक सक्रिय मालक '
                      'असणे आवश्यक.',
                ),
              ),
            ),
          ],
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.commonCancel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(
            context,
          ).pop(_UserEdit(role: _role, isActive: _active)),
          child: Text(l10n.t('Save changes', 'बदल जतन करा')),
        ),
      ],
    );
  }
}
