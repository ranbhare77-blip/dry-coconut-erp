import 'package:erp_ui/erp_ui.dart';
import 'package:flutter/material.dart';

import '../../../localization/app_localizations.dart';

class SplashPage extends StatelessWidget {
  const SplashPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      key: const Key('splash-page'),
      backgroundColor: AppColors.charcoalDeep,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const BrandMark(size: 64),
            const SizedBox(height: AppSpacing.xl),
            Text(
              l10n.appName,
              style: AppTypography.style(
                size: 22,
                weight: FontWeight.w800,
                color: AppColors.darkInk,
                letterSpacing: -0.4,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              l10n.t(
                'Opening your local workspace…',
                'तुमचे स्थानिक कार्यक्षेत्र उघडत आहे…',
              ),
              style: AppTypography.style(
                size: 12.5,
                weight: FontWeight.w500,
                color: AppColors.darkInkMuted,
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            const SizedBox(
              width: 26,
              height: 26,
              child: CircularProgressIndicator(strokeWidth: 2.4),
            ),
          ],
        ),
      ),
    );
  }
}
