import 'package:dry_coconut_erp/src/app/app_router.dart';
import 'package:dry_coconut_erp/src/features/settings/application/settings_controller.dart';
import 'package:dry_coconut_erp/src/features/settings/application/storage_controller.dart';
import 'package:dry_coconut_erp/src/localization/app_localizations.dart';
import 'package:erp_core/erp_core.dart';
import 'package:erp_data/erp_data.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadAppFonts);

  testWidgets('signed-in owner opens the dashboard of a fresh workspace', (
    tester,
  ) async {
    await pumpErpApp(tester);
    await signInTestOwner(tester);
    await tester.pumpAndSettle();

    final l10n = AppLocalizations.of(
      tester.element(find.byKey(const Key('dashboard-page'))),
    );
    final financialYear = FinancialYear.forDate(DateTime.now()).label;

    expect(find.byKey(const Key('dashboard-page')), findsOneWidget);
    expect(find.text(l10n.dashboardTitle), findsOneWidget);
    expect(find.text(financialYear), findsWidgets);
    expect(find.text(l10n.dashboardChecklistTitle), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('module catalogue opens a shipped module workspace', (
    tester,
  ) async {
    await pumpErpApp(tester);
    await signInTestOwner(tester);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey<String>('nav-modules')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('modules-page')), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('module-card-dashboard')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('module-card-purchases')),
      findsOneWidget,
    );

    await tester.enterText(find.byKey(const Key('module-search')), 'purchases');
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey<String>('module-card-purchases')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('module-card-sales')),
      findsNothing,
    );

    await tester.tap(find.byKey(const Key('module-card-purchases')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('purchase-page')), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.byKey(const ValueKey<String>('nav-modules')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('modules-page')), findsOneWidget);
  });

  testWidgets('language and theme can be changed from the shell', (
    tester,
  ) async {
    final preferences = await pumpErpApp(tester);

    await tester.tap(find.byKey(const Key('language-menu')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('मराठी').last);
    await tester.pumpAndSettle();

    expect(find.text('व्यवसायाचा आढावा'), findsOneWidget);
    expect(find.text('डॅशबोर्ड'), findsWidgets);
    expect(preferences.getString(SettingsController.languageKey), 'mr');

    await tester.tap(find.byKey(const Key('theme-toggle')));
    await tester.pumpAndSettle();

    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.themeMode, ThemeMode.dark);
    expect(preferences.getString(SettingsController.themeKey), 'dark');
    expect(tester.takeException(), isNull);
  });

  testWidgets('settings persists choices and resets to defaults', (
    tester,
  ) async {
    final preferences = await pumpErpApp(tester);

    await tester.tap(find.byKey(const ValueKey<String>('nav-settings')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('settings-page')), findsOneWidget);

    await tester.tap(find.byKey(const Key('theme-dark')));
    await tester.pumpAndSettle();
    expect(preferences.getString(SettingsController.themeKey), 'dark');

    await tester.tap(find.byKey(const Key('language-marathi')));
    await tester.pumpAndSettle();
    expect(find.text('सेटिंग्ज'), findsWidgets);
    expect(preferences.getString(SettingsController.languageKey), 'mr');

    await tester.ensureVisible(find.byKey(const Key('reset-preferences')));
    await tester.tap(find.byKey(const Key('reset-preferences')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('reset-confirm')), findsOneWidget);

    await tester.tap(find.byKey(const Key('reset-confirm')));
    await tester.pumpAndSettle();

    expect(preferences.getString(SettingsController.themeKey), isNull);
    expect(preferences.getString(SettingsController.languageKey), isNull);
    expect(find.text('English'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('settings shows live local database diagnostics', (tester) async {
    final storage = FakeStorageDiagnosticsRepository();
    await pumpErpApp(tester, storageRepository: storage);

    await tester.tap(find.byKey(const ValueKey<String>('nav-settings')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('storage-card')), findsOneWidget);
    expect(find.byKey(const Key('storage-schema')), findsOneWidget);
    expect(find.text('${ErpDatabaseSchema.currentVersion}'), findsOneWidget);
    expect(find.text(testWorkspaceMetadata.installationId), findsOneWidget);
    expect(storage.inspectCalls, 1);

    await tester.ensureVisible(
      find.byKey(const Key('storage-integrity-button')),
    );
    await tester.tap(find.byKey(const Key('storage-integrity-button')));
    await tester.pumpAndSettle();

    expect(storage.verifyCalls, 1);
    expect(
      find.textContaining(
        AppLocalizations.of(
          tester.element(find.byKey(const Key('settings-page'))),
        ).settingsStorageFullPassed,
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('Ctrl+K opens the palette and Enter opens the first result', (
    tester,
  ) async {
    await pumpErpApp(tester);

    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyK);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('command-palette-input')), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('command-palette-input')),
      'GST',
    );
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('palette-module-gst')),
      findsOneWidget,
    );

    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('gst-page')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('compact layout uses bottom navigation and keeps pages usable', (
    tester,
  ) async {
    await pumpErpApp(tester, size: const Size(390, 844));

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byKey(const Key('dashboard-page')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey<String>('nav-sales')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('sale-page')), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.byKey(const ValueKey<String>('nav-dashboard')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('dashboard-page')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('persisted dark theme and Marathi load at startup', (
    tester,
  ) async {
    await pumpErpApp(
      tester,
      initialPreferences: <String, Object>{
        SettingsController.themeKey: 'dark',
        SettingsController.languageKey: 'mr',
      },
    );

    expect(find.text('व्यवसायाचा आढावा'), findsOneWidget);
    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.themeMode, ThemeMode.dark);
  });

  testWidgets('unknown routes show a not-found page inside the shell', (
    tester,
  ) async {
    await pumpErpApp(tester);
    containerOf(tester).read(appRouterProvider).go('/missing-page');
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('not-found-page')), findsOneWidget);
    expect(find.text('Page not found'), findsWidgets);
    expect(find.text('Go to dashboard'), findsOneWidget);
    await tester.tap(find.text('Go to dashboard'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('dashboard-page')), findsOneWidget);
  });
}
