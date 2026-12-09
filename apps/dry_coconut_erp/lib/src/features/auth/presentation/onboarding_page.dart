import 'package:erp_core/erp_core.dart';
import 'package:erp_ui/erp_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../localization/app_localizations.dart';
import '../application/session_controller.dart';
import 'auth_scaffold.dart';

class OnboardingPage extends ConsumerStatefulWidget {
  const OnboardingPage({super.key});

  @override
  ConsumerState<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends ConsumerState<OnboardingPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _pinController = TextEditingController();
  final _confirmController = TextEditingController();
  bool _obscure = true;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _nameController.dispose();
    _pinController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref
          .read(sessionControllerProvider.notifier)
          .createOwner(
            name: _nameController.text.trim(),
            pin: _pinController.text,
          );
    } on AppFailure catch (failure) {
      setState(() => _error = failure.message);
    } on Object catch (error) {
      setState(() => _error = error.toString());
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AuthScaffold(
      key: const Key('onboarding-page'),
      eyebrow: l10n.t('First-time setup', 'प्रथम सेटअप'),
      title: l10n.t(
        'Create the workspace owner',
        'कार्यक्षेत्राचा मालक तयार करा',
      ),
      subtitle: l10n.t(
        'The owner has every permission. You can add accountants and staff '
            'later from Settings.',
        'मालकाकडे सर्व परवानग्या असतात. लेखापाल आणि कर्मचारी नंतर सेटिंग्जमधून '
            'जोडू शकता.',
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            TextFormField(
              key: const Key('owner-name'),
              controller: _nameController,
              autofocus: true,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                labelText: l10n.t('Owner name', 'मालकाचे नाव'),
                prefixIcon: const Icon(Icons.person_outline_rounded),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return l10n.t('Enter a name.', 'नाव प्रविष्ट करा.');
                }
                return null;
              },
            ),
            const SizedBox(height: AppSpacing.md),
            TextFormField(
              key: const Key('owner-pin'),
              controller: _pinController,
              obscureText: _obscure,
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.next,
              maxLength: 8,
              decoration: InputDecoration(
                labelText: l10n.t(
                  'Create a 4–8 digit PIN',
                  '४–८ अंकी पिन तयार करा',
                ),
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
              validator: (value) {
                if (value == null || !RegExp(r'^\d{4,8}$').hasMatch(value)) {
                  return l10n.t(
                    'The PIN must contain 4 to 8 digits.',
                    'पिनमध्ये ४ ते ८ अंक असावेत.',
                  );
                }
                return null;
              },
            ),
            const SizedBox(height: AppSpacing.md),
            TextFormField(
              key: const Key('owner-pin-confirm'),
              controller: _confirmController,
              obscureText: _obscure,
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.done,
              maxLength: 8,
              onFieldSubmitted: (_) => _submit(),
              decoration: InputDecoration(
                labelText: l10n.t('Confirm PIN', 'पिनची पुष्टी करा'),
                prefixIcon: const Icon(Icons.check_circle_outline_rounded),
                counterText: '',
              ),
              validator: (value) {
                if (value != _pinController.text) {
                  return l10n.t('The PINs do not match.', 'पिन जुळत नाहीत.');
                }
                return null;
              },
            ),
            if (_error != null) ...<Widget>[
              const SizedBox(height: AppSpacing.md),
              _ErrorNote(message: _error!),
            ],
            const SizedBox(height: AppSpacing.xl),
            FilledButton.icon(
              key: const Key('owner-create'),
              onPressed: _saving ? null : _submit,
              icon: _saving
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.arrow_forward_rounded, size: 18),
              label: Text(
                l10n.t(
                  'Create owner and continue',
                  'मालक तयार करा आणि पुढे जा',
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              l10n.t(
                'The PIN is stored as a salted PBKDF2 hash and never leaves '
                    'this device.',
                'पिन सॉल्टसह PBKDF2 हॅश म्हणून साठवला जातो आणि हे डिव्हाइस सोडत नाही.',
              ),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorNote extends StatelessWidget {
  const _ErrorNote({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: theme.colorScheme.errorContainer,
        borderRadius: BorderRadius.circular(AppRadii.md),
      ),
      child: Row(
        children: <Widget>[
          Icon(
            Icons.error_outline_rounded,
            size: 18,
            color: theme.colorScheme.onErrorContainer,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              message,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onErrorContainer,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
