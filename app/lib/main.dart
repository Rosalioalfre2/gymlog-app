import 'package:flutter/material.dart';

import 'app.dart';
import 'data/database.dart';
import 'features/workout/workout_scope.dart';
import 'features/workout/workout_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final db = await AppDatabase.open();
  runApp(
    WorkoutScope(
      store: WorkoutStore(db),
      // Pendiente: conectar a `pickExercise` del feature catálogo.
      pickExercise: (_) async => null,
      child: const GymLogApp(),
    ),
  );
}
