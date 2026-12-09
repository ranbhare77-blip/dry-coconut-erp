import 'package:dry_coconut_erp/src/app/app.dart';
import 'package:dry_coconut_erp/src/features/settings/application/settings_controller.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> loadAppFonts() async {
  final manrope = FontLoader('Manrope');
  for (final weight in <String>['400', '500', '600', '700', '800']) {
    manrope.addFont(rootBundle.load('assets/fonts/Manrope-$weight.ttf'));
  }
  await manrope.load();

  final devanagari = FontLoader('NotoSansDevanagari');
  for (final weight in <String>['400', '500', '600', '700']) {
    devanagari.addFont(
      rootBundle.load('assets/fonts/NotoSansDevanagari-$weight.ttf'),
    );
  }
  await devanagari.load();
}

Future<SharedPreferences> pumpErpApp(
  WidgetTester tester, {
  Map<String, Object> initialPreferences = const <String, Object>{},
  Size size = const Size(1400, 900),
}) async {
  SharedPreferences.setMockInitialValues(initialPreferences);
  final preferences = await SharedPreferences.getInstance();
  // `setSurfaceSize` only changes the render view constraints. MediaQuery reads
  // the FlutterView directly, so the view metrics must change as well.
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  await tester.pumpWidget(
    ProviderScope(
      overrides: <Override>[
        sharedPreferencesProvider.overrideWithValue(preferences),
      ],
      child: const ErpApp(),
    ),
  );
  await tester.pumpAndSettle();
  return preferences;
}

ProviderContainer containerOf(WidgetTester tester) {
  return ProviderScope.containerOf(
    tester.element(find.byType(ErpApp)),
    listen: false,
  );
}
