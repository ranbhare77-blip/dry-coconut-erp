import 'package:erp_core/erp_core.dart';
import 'package:erp_ui/erp_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/data_providers.dart';
import '../../../core/repository/repository_provider.dart';
import '../../../localization/app_localizations.dart';
import '../../../widgets/common.dart';
import '../../auth/application/session_controller.dart';

class CompanyPage extends ConsumerWidget {
  const CompanyPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final company = ref.watch(companyProvider);
    final canManage = ref.watch(canProvider(AppPermission.manageCompany));

    return AsyncPanel<CompanyProfile?>(
      value: company,
      onRetry: () => ref.invalidate(companyProvider),
      builder: (profile) {
        final resolved =
            profile ??
            CompanyProfile(
              legalName: '',
              tradeName: '',
              gstin: '',
              pan: '',
              addressLine1: '',
              addressLine2: '',
              city: '',
              state: 'Maharashtra',
              stateCode: '27',
              pincode: '',
              phone: '',
              email: '',
              bankName: '',
              bankAccountNumber: '',
              bankIfsc: '',
              allowNegativeStock: false,
              updatedAt: DateTime.now(),
            );
        return SingleChildScrollView(
          key: const Key('company-page'),
          padding: context.pagePadding,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 980),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  PageHeader(
                    eyebrow: l10n.t('Settings', 'सेटिंग्ज'),
                    title: l10n.t('Company profile', 'कंपनी प्रोफाइल'),
                    subtitle: l10n.t(
                      'Legal identity, GST registration, address and bank details used on documents and reports.',
                      'कागदपत्रे आणि अहवालांवर वापरले जाणारे कायदेशीर नाव, जीएसटी नोंदणी, पत्ता आणि बँक तपशील.',
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  _CompanyForm(
                    key: ValueKey<DateTime?>(resolved.updatedAt),
                    profile: resolved,
                    canEdit: canManage,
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

class _CompanyForm extends ConsumerStatefulWidget {
  const _CompanyForm({super.key, required this.profile, required this.canEdit});

  final CompanyProfile profile;
  final bool canEdit;

  @override
  ConsumerState<_CompanyForm> createState() => _CompanyFormState();
}

class _CompanyFormState extends ConsumerState<_CompanyForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _legalName;
  late final TextEditingController _tradeName;
  late final TextEditingController _gstin;
  late final TextEditingController _pan;
  late final TextEditingController _address1;
  late final TextEditingController _address2;
  late final TextEditingController _city;
  late final TextEditingController _state;
  late final TextEditingController _stateCode;
  late final TextEditingController _pincode;
  late final TextEditingController _phone;
  late final TextEditingController _email;
  late final TextEditingController _bankName;
  late final TextEditingController _bankAccount;
  late final TextEditingController _bankIfsc;
  late bool _allowNegativeStock;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final profile = widget.profile;
    _legalName = TextEditingController(text: profile.legalName);
    _tradeName = TextEditingController(text: profile.tradeName);
    _gstin = TextEditingController(text: profile.gstin);
    _pan = TextEditingController(text: profile.pan);
    _address1 = TextEditingController(text: profile.addressLine1);
    _address2 = TextEditingController(text: profile.addressLine2);
    _city = TextEditingController(text: profile.city);
    _state = TextEditingController(text: profile.state);
    _stateCode = TextEditingController(text: profile.stateCode);
    _pincode = TextEditingController(text: profile.pincode);
    _phone = TextEditingController(text: profile.phone);
    _email = TextEditingController(text: profile.email);
    _bankName = TextEditingController(text: profile.bankName);
    _bankAccount = TextEditingController(text: profile.bankAccountNumber);
    _bankIfsc = TextEditingController(text: profile.bankIfsc);
    _allowNegativeStock = profile.allowNegativeStock;
  }

  @override
  void dispose() {
    _legalName.dispose();
    _tradeName.dispose();
    _gstin.dispose();
    _pan.dispose();
    _address1.dispose();
    _address2.dispose();
    _city.dispose();
    _state.dispose();
    _stateCode.dispose();
    _pincode.dispose();
    _phone.dispose();
    _email.dispose();
    _bankName.dispose();
    _bankAccount.dispose();
    _bankIfsc.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    setState(() => _saving = true);
    final profile = CompanyProfile(
      legalName: _legalName.text.trim(),
      tradeName: _tradeName.text.trim(),
      gstin: _gstin.text.trim().toUpperCase(),
      pan: _pan.text.trim().toUpperCase(),
      addressLine1: _address1.text.trim(),
      addressLine2: _address2.text.trim(),
      city: _city.text.trim(),
      state: _state.text.trim(),
      stateCode: _stateCode.text.trim(),
      pincode: _pincode.text.trim(),
      phone: _phone.text.trim(),
      email: _email.text.trim(),
      bankName: _bankName.text.trim(),
      bankAccountNumber: _bankAccount.text.trim(),
      bankIfsc: _bankIfsc.text.trim().toUpperCase(),
      allowNegativeStock: _allowNegativeStock,
      updatedAt: DateTime.now(),
    );
    await runAction(
      context,
      () => ref
          .read(erpRepositoryProvider)
          .saveCompany(profile: profile, actor: ref.read(currentUserProvider)),
      success: AppLocalizations.of(
        context,
      ).t('Company profile saved.', 'कंपनी प्रोफाइल जतन झाले.'),
    );
    if (mounted) {
      setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                SectionHeader(
                  title: l10n.t('Legal identity', 'कायदेशीर ओळख'),
                  subtitle: l10n.t(
                    'Shown on invoices, the trial balance header and GST reports.',
                    'इनव्हॉइस, ताळेबंद शीर्षक आणि जीएसटी अहवालांवर दिसते.',
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                _ResponsiveRow(
                  children: <Widget>[
                    TextFormField(
                      key: const Key('company-legal-name'),
                      controller: _legalName,
                      enabled: widget.canEdit,
                      decoration: InputDecoration(
                        labelText: l10n.t('Legal name *', 'कायदेशीर नाव *'),
                      ),
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                          ? l10n.t(
                              'Enter the legal name.',
                              'कायदेशीर नाव प्रविष्ट करा.',
                            )
                          : null,
                    ),
                    TextFormField(
                      controller: _tradeName,
                      enabled: widget.canEdit,
                      decoration: InputDecoration(
                        labelText: l10n.t('Trade name', 'व्यापार नाव'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                _ResponsiveRow(
                  children: <Widget>[
                    TextFormField(
                      controller: _gstin,
                      enabled: widget.canEdit,
                      textCapitalization: TextCapitalization.characters,
                      maxLength: 15,
                      decoration: InputDecoration(
                        labelText: l10n.t('GSTIN', 'जीएसटीआयएन'),
                        counterText: '',
                      ),
                    ),
                    TextFormField(
                      controller: _pan,
                      enabled: widget.canEdit,
                      textCapitalization: TextCapitalization.characters,
                      maxLength: 10,
                      decoration: InputDecoration(
                        labelText: l10n.t('PAN', 'पॅन'),
                        counterText: '',
                      ),
                    ),
                    TextFormField(
                      controller: _phone,
                      enabled: widget.canEdit,
                      keyboardType: TextInputType.phone,
                      decoration: InputDecoration(
                        labelText: l10n.t('Phone', 'फोन'),
                      ),
                    ),
                    TextFormField(
                      controller: _email,
                      enabled: widget.canEdit,
                      keyboardType: TextInputType.emailAddress,
                      decoration: InputDecoration(
                        labelText: l10n.t('Email', 'ईमेल'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                TextFormField(
                  controller: _address1,
                  enabled: widget.canEdit,
                  decoration: InputDecoration(
                    labelText: l10n.t('Address line 1', 'पत्ता ओळ १'),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                TextFormField(
                  controller: _address2,
                  enabled: widget.canEdit,
                  decoration: InputDecoration(
                    labelText: l10n.t('Address line 2', 'पत्ता ओळ २'),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                _ResponsiveRow(
                  children: <Widget>[
                    TextFormField(
                      controller: _city,
                      enabled: widget.canEdit,
                      decoration: InputDecoration(
                        labelText: l10n.t('City', 'शहर'),
                      ),
                    ),
                    TextFormField(
                      controller: _state,
                      enabled: widget.canEdit,
                      decoration: InputDecoration(
                        labelText: l10n.t('State *', 'राज्य *'),
                      ),
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                          ? l10n.t('Enter a state.', 'राज्य प्रविष्ट करा.')
                          : null,
                    ),
                    TextFormField(
                      controller: _stateCode,
                      enabled: widget.canEdit,
                      maxLength: 2,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: l10n.t('State code *', 'राज्य कोड *'),
                        counterText: '',
                      ),
                      validator: (value) =>
                          value == null ||
                              !RegExp(r'^\d{2}$').hasMatch(value.trim())
                          ? l10n.t('2 digits', '२ अंक')
                          : null,
                    ),
                    TextFormField(
                      controller: _pincode,
                      enabled: widget.canEdit,
                      maxLength: 6,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: l10n.t('PIN code', 'पिन कोड'),
                        counterText: '',
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                SectionHeader(
                  title: l10n.t('Bank and stock policy', 'बँक आणि साठा धोरण'),
                  subtitle: l10n.t(
                    'Bank details appear on payment vouchers. Negative stock is blocked by default.',
                    'बँक तपशील देयक व्हाउचरवर दिसतात. ऋण साठा डीफॉल्टनुसार प्रतिबंधित आहे.',
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                _ResponsiveRow(
                  children: <Widget>[
                    TextFormField(
                      controller: _bankName,
                      enabled: widget.canEdit,
                      decoration: InputDecoration(
                        labelText: l10n.t('Bank name', 'बँकेचे नाव'),
                      ),
                    ),
                    TextFormField(
                      controller: _bankAccount,
                      enabled: widget.canEdit,
                      decoration: InputDecoration(
                        labelText: l10n.t('Account number', 'खाते क्रमांक'),
                      ),
                    ),
                    TextFormField(
                      controller: _bankIfsc,
                      enabled: widget.canEdit,
                      textCapitalization: TextCapitalization.characters,
                      maxLength: 11,
                      decoration: InputDecoration(
                        labelText: l10n.t('IFSC', 'आयएफएससी'),
                        counterText: '',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _allowNegativeStock,
                  onChanged: widget.canEdit
                      ? (value) => setState(() => _allowNegativeStock = value)
                      : null,
                  title: Text(
                    l10n.t(
                      'Allow selling more stock than available',
                      'उपलब्ध साठ्यापेक्षा जास्त विक्रीस परवानगी द्या',
                    ),
                  ),
                  subtitle: Text(
                    l10n.t(
                      'Leave off for a strict stock ledger.',
                      'कडक साठा खतावणीसाठी बंद ठेवा.',
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          if (widget.canEdit)
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton.icon(
                key: const Key('company-save'),
                onPressed: _saving ? null : _save,
                icon: _saving
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.save_outlined, size: 18),
                label: Text(
                  l10n.t('Save company profile', 'कंपनी प्रोफाइल जतन करा'),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ResponsiveRow extends StatelessWidget {
  const _ResponsiveRow({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 680) {
          return Column(
            children: <Widget>[
              for (var index = 0; index < children.length; index++) ...[
                children[index],
                if (index != children.length - 1)
                  const SizedBox(height: AppSpacing.md),
              ],
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            for (var index = 0; index < children.length; index++) ...[
              Expanded(child: children[index]),
              if (index != children.length - 1)
                const SizedBox(width: AppSpacing.md),
            ],
          ],
        );
      },
    );
  }
}
