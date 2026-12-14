import 'package:go_router/go_router.dart';

import 'new_workout_screen.dart';
import 'series_screen.dart';
import 'session_screen.dart';

/// Pantallas a pantalla completa del registro (sobre la barra de pestañas).
final workoutRoutes = [
  GoRoute(path: '/entreno/nuevo', builder: (_, _) => const NewWorkoutScreen()),
  GoRoute(
    path: '/entreno/:id',
    builder: (_, s) =>
        SessionScreen(workoutId: int.parse(s.pathParameters['id']!)),
    routes: [
      GoRoute(
        path: 'series/:weId',
        builder: (_, s) => SeriesScreen(
          workoutId: int.parse(s.pathParameters['id']!),
          workoutExerciseId: int.parse(s.pathParameters['weId']!),
        ),
      ),
    ],
  ),
];
