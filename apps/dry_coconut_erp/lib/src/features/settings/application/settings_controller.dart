import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../domain/app_settings.dart';

/// Overridden in `main` once SharedPreferences has loaded successfully.
final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError(
    'sharedPreferencesProvider must be overridden during bootstrap.',
  );
});

final settingsControllerProvider =
    NotifierProvider<SettingsController, AppSettings>(SettingsController.new);

final themeModeProvider = Provider<ThemeMode>(
  (ref) => ref.watch(
    settingsControllerProvider.select((settings) => settings.themeMode),
  ),
);

final localeProvider = Provider<Locale>(
  (ref) => ref.watch(
    settingsControllerProvider.select((settings) => settings.language.locale),
  ),
);

final class SettingsPersistenceException implements Exception {
  const SettingsPersistenceException();

  @override
  String toString() => 'Settings could not be saved on this device.';
}

final class SettingsController extends Notifier<AppSettings> {
  static const themeKey = 'settings.theme_mode';
  static const languageKey = 'settings.language';

  SharedPreferences get _preferences => ref.read(sharedPreferencesProvider);

  @override
  AppSettings build() {
    final preferences = ref.watch(sharedPreferencesProvider);
    return AppSettings(
      themeMode: _decodeThemeMode(preferences.getString(themeKey)),
      language: AppLanguage.fromCode(preferences.getString(languageKey)),
    );
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    if (state.themeMode == mode) {
      return;
    }
    state = state.copyWith(themeMode: mode);
    await _writeString(themeKey, _encodeThemeMode(mode));
  }

  Future<void> setLanguage(AppLanguage language) async {
    if (state.language == language) {
      return;
    }
    state = state.copyWith(language: language);
    await _writeString(languageKey, language.code);
  }

  Future<void> reset() async {
    if (state != const AppSettings()) {
      state = const AppSettings();
    }
    final themeRemoved = await _preferences.remove(themeKey);
    final languageRemoved = await _preferences.remove(languageKey);
    if (!themeRemoved || !languageRemoved) {
      throw const SettingsPersistenceException();
    }
  }

  Future<void> _writeString(String key, String value) async {
    final saved = await _preferences.setString(key, value);
    if (!saved) {
      throw const SettingsPersistenceException();
    }
  }

  static ThemeMode _decodeThemeMode(String? value) {
    return switch (value) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
  }

  static String _encodeThemeMode(ThemeMode mode) {
    return switch (mode) {
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
    };
  }
}
