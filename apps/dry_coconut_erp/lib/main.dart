import 'dart:io';

import 'package:erp_data/erp_data.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'src/app/app.dart';
import 'src/app/startup_error_app.dart';
import 'src/core/repository/repository_provider.dart';
import 'src/core/window/window_service.dart';
import 'src/features/settings/application/settings_controller.dart';
import 'src/features/settings/application/storage_controller.dart';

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

  ErpDatabase? database;
  try {
    final preferences = await SharedPreferences.getInstance();
    final supportDirectory = await getApplicationSupportDirectory();
    final databaseFile = File(
      p.join(supportDirectory.path, 'dry_coconut_erp.sqlite'),
    );

    final preparation = await DatabaseFileGuard().prepare(databaseFile);
    debugPrint('Local database: $preparation');

    database = ErpDatabase.open(databaseFile);
    final repository = DriftErpRepository(database, databaseFile: databaseFile);
    await repository.initialize();
    final workspace = await DriftWorkspaceMetadataRepository(
      database,
    ).loadOrCreate();
    final diagnostics = DriftStorageDiagnosticsRepository(
      database,
      databaseFile: databaseFile,
    );

    runApp(
      ProviderScope(
        overrides: <Override>[
          erpRepositoryProvider.overrideWithValue(repository),
          sharedPreferencesProvider.overrideWithValue(preferences),
          workspaceMetadataProvider.overrideWithValue(workspace),
          storageDiagnosticsRepositoryProvider.overrideWithValue(diagnostics),
        ],
        child: const ErpApp(),
      ),
    );
  } catch (error, stackTrace) {
    await database?.close();
    debugPrint('Bootstrap failed: $error\n$stackTrace');
    runApp(StartupErrorApp(error: error, onRetry: bootstrap));
  }
}
