import 'package:erp_core/erp_core.dart';
import 'package:erp_ui/erp_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../localization/app_localizations.dart';
import '../../../localization/labels.dart';
import '../application/session_controller.dart';
import 'auth_scaffold.dart';

class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key});

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  String? _selectedUserId;
  final _pinController = TextEditingController();
  bool _obscure = true;
  bool _signingIn = false;
  String? _error;

  @override
  void dispose() {
    _pinController.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    final userId = _selectedUserId;
    if (userId == null) {
      setState(
        () => _error = AppLocalizations.of(
          context,
        ).t('Choose a user first.', 'आधी वापरकर्ता निवडा.'),
      );
      return;
    }
    if (!RegExp(r'^\d{4,8}$').hasMatch(_pinController.text)) {
      setState(
        () => _error = AppLocalizations.of(
          context,
        ).t('Enter the 4–8 digit PIN.', '४–८ अंकी पिन प्रविष्ट करा.'),
      );
      return;
    }
    setState(() {
      _signingIn = true;
      _error = null;
    });
    try {
      await ref
          .read(sessionControllerProvider.notifier)
          .signIn(userId: userId, pin: _pinController.text);
    } on AppFailure catch (failure) {
      setState(() => _error = failure.message);
    } on Object catch (error) {
      setState(() => _error = error.toString());
    } finally {
      if (mounted) {
        setState(() => _signingIn = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final session = ref.watch(sessionControllerProvider);
    final users = session.valueOrNull?.users ?? const <AppUser>[];

    return AuthScaffold(
      key: const Key('login-page'),
      eyebrow: l10n.t('Welcome back', 'पुन्हा स्वागत आहे'),
      title: l10n.t(
        'Sign in to your workspace',
        'तुमच्या कार्यक्षेत्रात साइन इन करा',
      ),
      subtitle: l10n.t(
        'Users on this device can open the workspace with their PIN.',
        'या डिव्हाइसवरील वापरकर्ते त्यांच्या पिनने कार्यक्षेत्र उघडू शकतात.',
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          for (final user in users)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: _UserTile(
                key: ValueKey<String>('login-user-${user.id}'),
                user: user,
                selected: _selectedUserId == user.id,
                l10n: l10n,
                onTap: () {
                  setState(() {
                    _selectedUserId = user.id;
                    _error = null;
                  });
                },
              ),
            ),
          const SizedBox(height: AppSpacing.md),
          TextField(
            key: const Key('login-pin'),
            controller: _pinController,
            obscureText: _obscure,
            keyboardType: TextInputType.number,
            maxLength: 8,
            enabled: _selectedUserId != null,
            onSubmitted: (_) => _signIn(),
            decoration: InputDecoration(
              labelText: l10n.t('PIN', 'पिन'),
              prefixIcon: const Icon(Icons.pin_outlined),
              counterText: '',
              suffixIcon: IconButton(
                onPressed: () => setState(() => _obscure = !_obscure),
                icon: Icon(
                  _obscure
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
              ),
            ),
          ),
          if (_error != null) ...<Widget>[
            const SizedBox(height: AppSpacing.md),
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.errorContainer,
                borderRadius: BorderRadius.circular(AppRadii.md),
              ),
              child: Text(
                _error!,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onErrorContainer,
                ),
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.xl),
          FilledButton.icon(
            key: const Key('login-submit'),
            onPressed: _signingIn || _selectedUserId == null ? null : _signIn,
            icon: _signingIn
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.login_rounded, size: 18),
            label: Text(l10n.t('Sign in', 'साइन इन करा')),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            l10n.t(
              'Five incorrect attempts lock the account for two minutes.',
              'पाच चुकीच्या प्रयत्नांनंतर खाते दोन मिनिटांसाठी लॉक होते.',
            ),
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _UserTile extends StatelessWidget {
  const _UserTile({
    super.key,
    required this.user,
    required this.selected,
    required this.l10n,
    required this.onTap,
  });

  final AppUser user;
  final bool selected;
  final AppLocalizations l10n;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: selected
          ? theme.colorScheme.primaryContainer
          : theme.colorScheme.surfaceContainerLow,
      borderRadius: AppRadii.control,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadii.control,
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm + 2,
          ),
          decoration: BoxDecoration(
            borderRadius: AppRadii.control,
            border: Border.all(
              color: selected
                  ? theme.colorScheme.primary
                  : theme.colorScheme.outlineVariant,
            ),
          ),
          child: Row(
            children: <Widget>[
              CircleAvatar(
                radius: 17,
                backgroundColor: selected
                    ? theme.colorScheme.primary
                    : theme.colorScheme.surfaceContainerHigh,
                child: Text(
                  user.initials,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: selected
                        ? theme.colorScheme.onPrimary
                        : theme.colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      user.name,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      l10n.roleLabel(user.role),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                selected
                    ? Icons.radio_button_checked_rounded
                    : Icons.radio_button_off_rounded,
                size: 19,
                color: selected
                    ? theme.colorScheme.primary
                    : theme.colorScheme.outline,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
