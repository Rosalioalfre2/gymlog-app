import 'dart:async';

import 'package:flutter/material.dart';

import 'app.dart';
import 'data/database.dart';
import 'features/catalog/catalog_screen.dart';
import 'features/settings/app_prefs.dart';
import 'features/settings/app_scope.dart';
import 'features/workout/workout_scope.dart';
import 'features/workout/workout_store.dart';

/// Raíz de la app. Tras restaurar un respaldo la base se reemplaza en disco:
/// [reopen] abre una nueva conexión y reconstruye todo el árbol con ella.
class AppRoot extends StatefulWidget {
  const AppRoot({super.key, required this.prefs});
  final AppPrefs prefs;

  /// Reabre la base y reconstruye la app (la llama la restauración de respaldo).
  static Future<void> reopen() => _state!._reopen();
  static _AppRootState? _state;

  @override
  State<AppRoot> createState() => _AppRootState();
}

class _AppRootState extends State<AppRoot> {
  Key _key = UniqueKey();

  @override
  void initState() {
    super.initState();
    AppRoot._state = this;
  }

  @override
  void dispose() {
    if (AppRoot._state == this) AppRoot._state = null;
    super.dispose();
  }

  Future<void> _reopen() async {
    final db = await AppDatabase.open();
    if (!mounted) return;
    setState(() {
      appDb = db;
      _key = UniqueKey();
    });
  }

  @override
  Widget build(BuildContext context) => KeyedSubtree(
    key: _key,
    child: AppScope(
      db: appDb,
      prefs: widget.prefs,
      child: WorkoutScope(
        store: WorkoutStore(appDb),
        pickExercise: (context) => pickExercise(context, appDb),
        child: const GymLogApp(),
      ),
    ),
  );
}
