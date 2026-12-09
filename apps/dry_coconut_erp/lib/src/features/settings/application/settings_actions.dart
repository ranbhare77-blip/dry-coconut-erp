import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../localization/app_localizations.dart';
import '../domain/app_settings.dart';
import 'settings_controller.dart';

/// Persists a theme change and surfaces storage failures without hiding them.
Future<void> applyThemeMode(
  BuildContext context,
  WidgetRef ref,
  ThemeMode mode,
) async {
  try {
    await ref.read(settingsControllerProvider.notifier).setThemeMode(mode);
  } on SettingsPersistenceException {
    if (!context.mounted) {
      return;
    }
    _showSaveError(context);
  }
}

Future<void> applyLanguage(
  BuildContext context,
  WidgetRef ref,
  AppLanguage language,
) async {
  try {
    await ref.read(settingsControllerProvider.notifier).setLanguage(language);
  } on SettingsPersistenceException {
    if (!context.mounted) {
      return;
    }
    _showSaveError(context);
  }
}

Future<bool> resetPreferences(BuildContext context, WidgetRef ref) async {
  try {
    await ref.read(settingsControllerProvider.notifier).reset();
    return true;
  } on SettingsPersistenceException {
    if (!context.mounted) {
      return false;
    }
    _showSaveError(context);
    return false;
  }
}

void _showSaveError(BuildContext context) {
  if (!context.mounted) {
    return;
  }
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(content: Text(AppLocalizations.of(context).settingsSaveError)),
    );
}
