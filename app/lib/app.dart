import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'data/database.dart';
import 'features/catalog/catalog_screen.dart';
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
          StatefulShellBranch(routes: [
            GoRoute(
              path: t.path,
              builder: (_, _) => switch (t.path) {
                '/inicio' => const HomeScreen(),
                '/catalogo' => CatalogScreen(db: appDb),
                _ => Center(child: Text(t.label)),
              },
            ),
          ]),
      ],
    ),
  ],
);

final router = buildRouter();

class GymLogApp extends StatelessWidget {
  const GymLogApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp.router(
        title: 'GymLog',
        theme: buildTheme(),
        routerConfig: router,
      );
}
