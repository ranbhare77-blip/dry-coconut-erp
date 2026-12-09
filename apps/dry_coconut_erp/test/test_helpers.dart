import 'package:dry_coconut_erp/src/app/app.dart';
import 'package:dry_coconut_erp/src/core/repository/repository_provider.dart';
import 'package:dry_coconut_erp/src/features/auth/application/session_controller.dart';
import 'package:dry_coconut_erp/src/features/settings/application/settings_controller.dart';
import 'package:dry_coconut_erp/src/features/settings/application/storage_controller.dart';
import 'package:erp_core/erp_core.dart';
import 'package:erp_data/erp_data.dart';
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

final WorkspaceMetadata testWorkspaceMetadata = WorkspaceMetadata(
  installationId: '8b6f5b5e-4d7e-4c1b-9a45-2d2f0b6a1c33',
  createdAt: DateTime.utc(2026, 4, 1, 9),
  lastOpenedAt: DateTime.utc(2026, 6, 1, 10),
);

StorageDiagnostics testStorageDiagnostics({
  bool fullCheck = false,
  bool healthy = true,
  List<String> integrityErrors = const <String>[],
}) {
  return StorageDiagnostics(
    schemaVersion: ErpDatabaseSchema.currentVersion,
    sqliteVersion: '3.50.0',
    journalMode: 'wal',
    pageSize: 4096,
    pageCount: 12,
    freePages: 2,
    databaseBytes: 49152,
    foreignKeysEnabled: healthy,
    integrityErrors: integrityErrors,
    foreignKeyErrors: const <String>[],
    fullCheck: fullCheck,
    checkedAt: DateTime.utc(2026, 6, 1, 10, 30),
  );
}

final class FakeStorageDiagnosticsRepository
    implements StorageDiagnosticsRepository {
  FakeStorageDiagnosticsRepository({
    StorageDiagnostics? inspection,
    StorageDiagnostics? verification,
    this.inspectionError,
  }) : inspection = inspection ?? testStorageDiagnostics(),
       verification = verification ?? testStorageDiagnostics(fullCheck: true);

  final StorageDiagnostics inspection;
  final StorageDiagnostics verification;
  final Object? inspectionError;

  int inspectCalls = 0;
  int verifyCalls = 0;

  @override
  Future<StorageDiagnostics> inspect() async {
    inspectCalls++;
    final error = inspectionError;
    if (error != null) {
      throw error;
    }
    return inspection;
  }

  @override
  Future<StorageDiagnostics> verify() async {
    verifyCalls++;
    return verification;
  }
}

Future<SharedPreferences> pumpErpApp(
  WidgetTester tester, {
  Map<String, Object> initialPreferences = const <String, Object>{},
  Size size = const Size(1400, 900),
  WorkspaceMetadata? workspace,
  StorageDiagnosticsRepository? storageRepository,
  bool signInAsOwner = true,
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
        erpRepositoryProvider.overrideWithValue(
          DriftErpRepository(ErpDatabase.memory()),
        ),
        sharedPreferencesProvider.overrideWithValue(preferences),
        workspaceMetadataProvider.overrideWithValue(
          workspace ?? testWorkspaceMetadata,
        ),
        storageDiagnosticsRepositoryProvider.overrideWithValue(
          storageRepository ?? FakeStorageDiagnosticsRepository(),
        ),
      ],
      child: const ErpApp(),
    ),
  );
  await tester.pumpAndSettle();
  if (signInAsOwner) {
    await signInTestOwner(tester);
    await tester.pumpAndSettle();
  }
  return preferences;
}

ProviderContainer containerOf(WidgetTester tester) {
  return ProviderScope.containerOf(
    tester.element(find.byType(ErpApp)),
    listen: false,
  );
}

/// Creates an owner against the in-memory repository and signs the session in.
/// Idempotent: returns the current user when a session is already active.
Future<AppUser> signInTestOwner(WidgetTester tester) async {
  final container = containerOf(tester);
  final current = container
      .read(sessionControllerProvider)
      .valueOrNull
      ?.currentUser;
  if (current != null) {
    return current;
  }
  final controller = container.read(sessionControllerProvider.notifier);
  return controller.createOwner(name: 'Test Owner', pin: '1234');
}

Future<void> pumpAndSettleErp(WidgetTester tester) async {
  await tester.pumpAndSettle(const Duration(milliseconds: 100));
}
