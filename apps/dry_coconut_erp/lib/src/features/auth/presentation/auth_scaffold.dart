import 'package:erp_ui/erp_ui.dart';
import 'package:flutter/material.dart';

import '../../../localization/app_localizations.dart';

/// Two-pane premium frame shared by onboarding and sign-in.
class AuthScaffold extends StatelessWidget {
  const AuthScaffold({
    super.key,
    required this.eyebrow,
    required this.title,
    required this.subtitle,
    required this.child,
    this.footer,
  });

  final String eyebrow;
  final String title;
  final String subtitle;
  final Widget child;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      body: ColoredBox(
        color: AppColors.ivory,
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth >= 980;
              if (!wide) {
                return SingleChildScrollView(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      const _CompactBrand(),
                      const SizedBox(height: AppSpacing.xl),
                      _FormCard(
                        eyebrow: eyebrow,
                        title: title,
                        subtitle: subtitle,
                        child: child,
                        footer: footer,
                      ),
                    ],
                  ),
                );
              }
              return Row(
                children: <Widget>[
                  const Expanded(flex: 5, child: _BrandPanel()),
                  Expanded(
                    flex: 4,
                    child: Center(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(AppSpacing.xxl),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 470),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: <Widget>[
                              _FormCard(
                                eyebrow: eyebrow,
                                title: title,
                                subtitle: subtitle,
                                child: child,
                                footer: footer,
                              ),
                              const SizedBox(height: AppSpacing.lg),
                              Text(
                                l10n.t(
                                  'Offline · your data stays on this device',
                                  'ऑफलाइन · तुमचा डेटा या डिव्हाइसवरच राहतो',
                                ),
                                textAlign: TextAlign.center,
                                style: Theme.of(context).textTheme.bodySmall
                                    ?.copyWith(color: AppColors.inkMuted),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _FormCard extends StatelessWidget {
  const _FormCard({
    required this.eyebrow,
    required this.title,
    required this.subtitle,
    required this.child,
    this.footer,
  });

  final String eyebrow;
  final String title;
  final String subtitle;
  final Widget child;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.xxl),
      radius: AppRadii.lg,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            eyebrow.toUpperCase(),
            style: AppTypography.style(
              size: 10.5,
              weight: FontWeight.w800,
              color: AppColors.orangeDeep,
              letterSpacing: 1.3,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(title, style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: AppSpacing.sm),
          Text(
            subtitle,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              height: 1.5,
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          child,
          if (footer != null) ...<Widget>[
            const SizedBox(height: AppSpacing.xl),
            footer!,
          ],
        ],
      ),
    );
  }
}

class _CompactBrand extends StatelessWidget {
  const _CompactBrand();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        const BrandMark(size: 40),
        const SizedBox(width: AppSpacing.md),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              AppLocalizations.of(context).appName,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            Text(
              AppLocalizations.of(context).appTagline,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _BrandPanel extends StatelessWidget {
  const _BrandPanel();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadii.lg),
        child: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: <Color>[Color(0xFF202528), Color(0xFF0E1113)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
            ),
            Positioned(
              right: -120,
              top: -80,
              child: Container(
                width: 420,
                height: 420,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: <Color>[
                      AppColors.orange.withValues(alpha: 0.28),
                      AppColors.orange.withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.xxl),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const AppLogo(onDark: true, markSize: 44),
                  const Spacer(),
                  Text(
                    l10n.t(
                      'Dry coconut trading,\nwithout the paperwork.',
                      'ड्राय कॉकणट व्यापार,\nकागदपत्रांशिवाय.',
                    ),
                    style: AppTypography.style(
                      size: 40,
                      weight: FontWeight.w800,
                      color: AppColors.darkInk,
                      height: 1.12,
                      letterSpacing: -1.1,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 440),
                    child: Text(
                      l10n.t(
                        'Purchases, sales, returns, stock, GST and a complete '
                            'double-entry ledger — in one local, bilingual '
                            'workspace.',
                        'खरेदी, विक्री, परत, साठा, जीएसटी आणि संपूर्ण दुहेरी-नोंद '
                            'हिशोब — एकाच स्थानिक, द्विभाषिक कार्यक्षेत्रात.',
                      ),
                      style: AppTypography.style(
                        size: 14,
                        weight: FontWeight.w500,
                        color: AppColors.darkInkMuted,
                        height: 1.6,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xxl),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    children: <Widget>[
                      _FeatureChip(
                        icon: Icons.scale_outlined,
                        label: l10n.t('KG · Pieces · Bags', 'किलो · नग · गोणी'),
                      ),
                      _FeatureChip(
                        icon: Icons.percent_rounded,
                        label: l10n.t('GST ready', 'जीएसटी सज्ज'),
                      ),
                      _FeatureChip(
                        icon: Icons.lock_outline_rounded,
                        label: l10n.t('Approval control', 'मंजुरी नियंत्रण'),
                      ),
                      _FeatureChip(
                        icon: Icons.wifi_off_rounded,
                        label: l10n.t('Fully offline', 'पूर्णपणे ऑफलाइन'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FeatureChip extends StatelessWidget {
  const _FeatureChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(AppRadii.pill),
        border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 14, color: AppColors.orange),
          const SizedBox(width: 7),
          Text(
            label,
            style: AppTypography.style(
              size: 11.5,
              weight: FontWeight.w700,
              color: AppColors.darkInk,
            ),
          ),
        ],
      ),
    );
  }
}
