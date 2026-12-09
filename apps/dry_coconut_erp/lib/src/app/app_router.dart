import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/dashboard/presentation/dashboard_page.dart';
import '../features/modules/presentation/module_catalogue_page.dart';
import '../features/modules/presentation/module_detail_page.dart';
import '../features/settings/presentation/settings_page.dart';
import '../features/shell/presentation/app_shell.dart';
import '../features/shell/presentation/navigation.dart';
import 'not_found_page.dart';

abstract final class AppRoutes {
  static const String dashboard = '/dashboard';
  static const String modules = '/modules';
  static const String settings = '/settings';

  static String moduleDetail(String moduleId) => '/modules/$moduleId';
}

final appRouterProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    initialLocation: AppRoutes.dashboard,
    routes: <RouteBase>[
      ShellRoute(
        builder: (context, state, child) =>
            AppShell(location: state.uri.path, child: child),
        routes: <RouteBase>[
          GoRoute(
            path: AppRoutes.dashboard,
            builder: (context, state) => const DashboardPage(),
          ),
          GoRoute(
            path: AppRoutes.modules,
            builder: (context, state) => const ModuleCataloguePage(),
          ),
          GoRoute(
            path: '/modules/:moduleId',
            builder: (context, state) => ModuleDetailPage(
              moduleId: state.pathParameters['moduleId'] ?? '',
            ),
          ),
          GoRoute(
            path: AppRoutes.settings,
            builder: (context, state) => const SettingsPage(),
          ),
          for (final destination in NavDestination.values)
            if (destination.plannedModuleId != null)
              GoRoute(
                path: destination.path,
                builder: (context, state) =>
                    ModuleDetailPage(moduleId: destination.plannedModuleId!),
              ),
        ],
      ),
    ],
    errorBuilder: (context, state) => AppShell(
      location: state.uri.path,
      child: NotFoundPage(location: state.uri.toString()),
    ),
  );
  ref.onDispose(router.dispose);
  return router;
});
