import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'features/gyms/gyms_screen.dart';
import 'features/report/progress_screen.dart';
import 'features/report/report_screen.dart';
import 'features/settings/edit_profile_screen.dart';
import 'features/settings/settings_screen.dart';
import 'theme.dart';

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

// Pantallas ya implementadas por pestaña; el resto muestra un marcador.
final _tabScreens = <String, Widget Function()>{
  '/progreso': () => const ProgressScreen(),
  '/ajustes': () => const SettingsScreen(),
};

final router = GoRouter(
  initialLocation: '/inicio',
  routes: [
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
          StatefulShellBranch(routes: [
            GoRoute(
              path: t.path,
              builder: (_, _) =>
                  _tabScreens[t.path]?.call() ?? Center(child: Text(t.label)),
            ),
          ]),
      ],
    ),
  ],
);

class GymLogApp extends StatelessWidget {
  const GymLogApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp.router(
        title: 'GymLog',
        theme: buildTheme(),
        routerConfig: router,
      );
}
