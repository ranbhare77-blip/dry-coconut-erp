import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'src/app/app.dart';
import 'src/app/startup_error_app.dart';
import 'src/core/window/window_service.dart';
import 'src/features/settings/application/settings_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await bootstrap();
}

Future<void> bootstrap() async {
  try {
    await WindowService.initialize();
  } catch (error, stackTrace) {
    // The native runner can still display a usable window if optional window
    // management fails, so bootstrap continues and the failure is logged.
    debugPrint('Window configuration failed: $error\n$stackTrace');
  }

  try {
    final preferences = await SharedPreferences.getInstance();
    runApp(
      ProviderScope(
        overrides: <Override>[
          sharedPreferencesProvider.overrideWithValue(preferences),
        ],
        child: const ErpApp(),
      ),
    );
  } catch (error, stackTrace) {
    debugPrint('Bootstrap failed: $error\n$stackTrace');
    runApp(StartupErrorApp(error: error, onRetry: bootstrap));
  }
}
