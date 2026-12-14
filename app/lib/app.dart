import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'data/database.dart';
import 'features/catalog/catalog_screen.dart';
import 'features/gyms/gyms_screen.dart';
import 'features/report/progress_screen.dart';
import 'features/report/report_screen.dart';
import 'features/settings/edit_profile_screen.dart';
import 'features/settings/app_scope.dart';
import 'features/settings/settings_screen.dart';
import 'features/share/db_share_data_source.dart';
import 'features/share/share_screen.dart';
import 'features/workout/home_screen.dart';
import 'features/workout/routes.dart';
import 'theme.dart';

/// Base de datos compartida; la abre main() antes de arrancar la app.
late AppDatabase appDb;

class _Tab {
  const _Tab(this.path, this.label, this.icon);
  final String path;
  final String label;
  final IconData icon;
}

const _tabs = [
  _Tab('/inicio', 'Inicio', Icons.home_outlined),
  _Tab('/catalogo', 'Catálogo', Icons.fitness_center),
  _Tab('/progreso', 'Progreso', Icons.show_chart),
  _Tab('/ajustes', 'Ajustes', Icons.settings_outlined),
];

GoRouter buildRouter() => GoRouter(
  initialLocation: '/inicio',
  routes: [
    ...workoutRoutes,
    GoRoute(
      path: '/compartir',
      builder: (context, _) {
        final scope = AppScope.of(context);
        return ShareScreen(source: DbShareDataSource(scope.db, scope.prefs));
      },
    ),
    GoRoute(path: '/reporte', builder: (_, _) => const ReportScreen()),
    GoRoute(path: '/gimnasios', builder: (_, _) => const GymsScreen()),
    GoRoute(path: '/perfil', builder: (_, _) => const EditProfileScreen()),
    StatefulShellRoute.indexedStack(
      builder: (context, state, shell) => Scaffold(
        body: shell,
        bottomNavigationBar: NavigationBar(
          selectedIndex: shell.currentIndex,
          onDestinationSelected: (i) =>
              shell.goBranch(i, initialLocation: i == shell.currentIndex),
          destinations: [
            for (final t in _tabs)
              NavigationDestination(icon: Icon(t.icon), label: t.label),
          ],
        ),
      ),
      branches: [
        for (final t in _tabs)
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: t.path,
                builder: (_, _) => switch (t.path) {
                  '/inicio' => const HomeScreen(),
                  '/catalogo' => CatalogScreen(db: appDb),
                  '/progreso' => const ProgressScreen(),
                  '/ajustes' => const SettingsScreen(),
                  _ => Center(child: Text(t.label)),
                },
              ),
            ],
          ),
      ],
    ),
  ],
);

final router = buildRouter();

/// Mensajes que deben sobrevivir a la reconstrucción del árbol (p. ej. al restaurar).
final rootMessengerKey = GlobalKey<ScaffoldMessengerState>();

class GymLogApp extends StatelessWidget {
  const GymLogApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp.router(
    title: 'GymLog',
    scaffoldMessengerKey: rootMessengerKey,
    theme: buildTheme(),
    routerConfig: router,
  );
}
