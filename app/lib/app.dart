import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'data/database.dart';
import 'features/catalog/catalog_screen.dart';
import 'features/gyms/gyms_screen.dart';
import 'features/measurements/compare_measurements_screen.dart';
import 'features/measurements/log_measurement_screen.dart';
import 'features/measurements/measurements_logic.dart';
import 'features/report/progress_screen.dart';
import 'features/report/report_screen.dart';
import 'features/settings/edit_profile_screen.dart';
import 'features/settings/app_scope.dart';
import 'features/settings/settings_screen.dart';
import 'features/share/db_share_data_source.dart';
import 'features/share/share_screen.dart';
import 'features/workout/home_screen.dart';
import 'features/workout/routes.dart';
import 'l10n/l10n.dart';
import 'theme.dart';

/// Base de datos compartida; la abre main() antes de arrancar la app.
late AppDatabase appDb;

class _Tab {
  const _Tab(this.path, this.label, this.icon);
  final String path;
  final String Function(AppLocalizations) label;
  final IconData icon;
}

final _tabs = [
  _Tab('/inicio', (l) => l.navHome, Icons.home_outlined),
  _Tab('/catalogo', (l) => l.navCatalog, Icons.fitness_center),
  _Tab('/progreso', (l) => l.navProgress, Icons.show_chart),
  _Tab('/ajustes', (l) => l.navSettings, Icons.settings_outlined),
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
    GoRoute(
      path: '/medidas/registrar',
      builder: (_, state) {
        final fName = state.uri.queryParameters['field'];
        MeasurementField? field;
        if (fName != null) {
          for (final v in MeasurementField.values) {
            if (v.name == fName) {
              field = v;
              break;
            }
          }
        }
        return LogMeasurementScreen(initialField: field);
      },
    ),
    GoRoute(
      path: '/medidas/comparar',
      builder: (_, _) => const CompareMeasurementsScreen(),
    ),
    GoRoute(path: '/gimnasios', builder: (_, _) => const GymsScreen()),
    GoRoute(path: '/perfil', builder: (_, _) => const EditProfileScreen()),
    StatefulShellRoute.indexedStack(
      builder: (context, state, shell) {
        final l10n = l10nOf(context);
        return Scaffold(
          body: shell,
          bottomNavigationBar: NavigationBar(
            selectedIndex: shell.currentIndex,
            onDestinationSelected: (i) =>
                shell.goBranch(i, initialLocation: i == shell.currentIndex),
            destinations: [
              for (final t in _tabs)
                NavigationDestination(icon: Icon(t.icon), label: t.label(l10n)),
            ],
          ),
        );
      },
      branches: [
        for (final t in _tabs)
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: t.path,
                builder: (context, _) => switch (t.path) {
                  '/inicio' => const HomeScreen(),
                  '/catalogo' => CatalogScreen(db: appDb),
                  '/progreso' => const ProgressScreen(),
                  '/ajustes' => const SettingsScreen(),
                  _ => Center(child: Text(t.label(l10nOf(context)))),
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
  Widget build(BuildContext context) {
    final prefs = AppScope.of(context).prefs;
    return ListenableBuilder(
      listenable: prefs,
      builder: (_, _) => MaterialApp.router(
        title: 'GymLog',
        scaffoldMessengerKey: rootMessengerKey,
        theme: buildTheme(),
        locale: prefs.locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        routerConfig: router,
      ),
    );
  }
}
