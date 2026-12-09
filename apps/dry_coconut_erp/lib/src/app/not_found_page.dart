import 'package:erp_ui/erp_ui.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../app/app_router.dart';
import '../localization/app_localizations.dart';

class NotFoundPage extends StatelessWidget {
  const NotFoundPage({super.key, required this.location});

  final String location;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Center(
      key: const Key('not-found-page'),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: EmptyState(
          icon: Icons.explore_outlined,
          title: l10n.notFoundTitle,
          message: '${l10n.notFoundBody}\n$location',
          action: FilledButton.icon(
            onPressed: () => context.go(AppRoutes.dashboard),
            icon: const Icon(Icons.space_dashboard_outlined),
            label: Text(l10n.notFoundGoDashboard),
          ),
        ),
      ),
    );
  }
}
