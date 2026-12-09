import 'package:dry_coconut_erp/src/features/settings/application/settings_controller.dart';
import 'package:dry_coconut_erp/src/features/settings/domain/app_settings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<SharedPreferences> _preferences() async {
  return SharedPreferences.getInstance();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('defaults to the system theme and English', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final preferences = await _preferences();
    final container = ProviderContainer(
      overrides: <Override>[
        sharedPreferencesProvider.overrideWithValue(preferences),
      ],
    );
    addTearDown(container.dispose);

    expect(container.read(settingsControllerProvider), const AppSettings());
    expect(container.read(themeModeProvider), ThemeMode.system);
    expect(container.read(localeProvider), const Locale('en'));
  });

  test('loads persisted theme and language', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      SettingsController.themeKey: 'dark',
      SettingsController.languageKey: 'mr',
    });
    final preferences = await _preferences();
    final container = ProviderContainer(
      overrides: <Override>[
        sharedPreferencesProvider.overrideWithValue(preferences),
      ],
    );
    addTearDown(container.dispose);

    final settings = container.read(settingsControllerProvider);
    expect(settings.themeMode, ThemeMode.dark);
    expect(settings.language, AppLanguage.marathi);
    expect(container.read(localeProvider), const Locale('mr'));
  });

  test('persists changes and resets stored preferences', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final preferences = await _preferences();
    final container = ProviderContainer(
      overrides: <Override>[
        sharedPreferencesProvider.overrideWithValue(preferences),
      ],
    );
    addTearDown(container.dispose);

    final controller = container.read(settingsControllerProvider.notifier);
    await controller.setThemeMode(ThemeMode.light);
    await controller.setLanguage(AppLanguage.marathi);

    expect(preferences.getString(SettingsController.themeKey), 'light');
    expect(preferences.getString(SettingsController.languageKey), 'mr');
    expect(container.read(themeModeProvider), ThemeMode.light);
    expect(container.read(localeProvider), const Locale('mr'));

    await controller.reset();

    expect(container.read(settingsControllerProvider), const AppSettings());
    expect(preferences.getString(SettingsController.themeKey), isNull);
    expect(preferences.getString(SettingsController.languageKey), isNull);
  });

  test('same-value updates do not rewrite storage', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final preferences = await _preferences();
    final container = ProviderContainer(
      overrides: <Override>[
        sharedPreferencesProvider.overrideWithValue(preferences),
      ],
    );
    addTearDown(container.dispose);

    final controller = container.read(settingsControllerProvider.notifier);
    await controller.setThemeMode(ThemeMode.system);
    await controller.setLanguage(AppLanguage.english);

    expect(preferences.getString(SettingsController.themeKey), isNull);
    expect(preferences.getString(SettingsController.languageKey), isNull);
  });
}
