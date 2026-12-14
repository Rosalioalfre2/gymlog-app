import 'package:flutter/material.dart';

import 'app.dart';
import 'data/database.dart';
import 'features/catalog/catalog_data.dart';
import 'features/catalog/catalog_screen.dart';
import 'features/workout/workout_scope.dart';
import 'features/workout/workout_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  appDb = await AppDatabase.open();
  await ensureCatalogLoaded(appDb);
  runApp(
    WorkoutScope(
      store: WorkoutStore(appDb),
      pickExercise: (context) => pickExercise(context, appDb),
      child: const GymLogApp(),
    ),
  );
}
