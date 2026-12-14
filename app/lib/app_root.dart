import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import 'app.dart';
import 'data/database.dart';
import 'features/backup/backup_service.dart';
import 'features/catalog/catalog_screen.dart';
import 'features/settings/app_prefs.dart';
import 'features/settings/app_scope.dart';
import 'features/workout/workout_scope.dart';
import 'features/workout/workout_store.dart';
import 'theme.dart';

/// Raíz de la app. Al restaurar un respaldo: [suspend] desmonta las pantallas
/// (muestra "Restaurando…") para cerrar la base sin que nadie la use y
/// [reopen] abre una nueva conexión y reconstruye todo el árbol con ella.
class AppRoot extends StatefulWidget {
  const AppRoot({
    super.key,
    required this.prefs,
    this.openDatabase = AppDatabase.open,
  });
  final AppPrefs prefs;
  final Future<AppDatabase> Function() openDatabase;

  /// Desmonta el árbol y espera a que se dibuje la pantalla de espera.
  static Future<void> suspend() async => _mounted()._suspend();

  /// Reabre la base, reconstruye la app y muestra [message] en un SnackBar.
  static Future<void> reopen([String? message]) async =>
      _mounted()._reopen(message);

  static _AppRootState _mounted() {
    final s = _state;
    if (s == null || !s.mounted) {
      throw BackupException('La app no está lista. Intenta de nuevo.');
    }
    return s;
  }

  static _AppRootState? _state;

  @override
  State<AppRoot> createState() => _AppRootState();
}

class _AppRootState extends State<AppRoot> {
  Key _key = UniqueKey();
  bool _restoring = false;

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

  Future<void> _suspend() async {
    setState(() => _restoring = true);
    await WidgetsBinding.instance.endOfFrame;
  }

  Future<void> _reopen(String? message) async {
    final db = await widget.openDatabase();
    try {
      // Fuerza la apertura real (migraciones) para fallar aquí y no después.
      await db.customSelect('SELECT 1').get();
    } catch (_) {
      await db.close();
      rethrow;
    }
    if (!mounted) {
      await db.close();
      return;
    }
    setState(() {
      appDb = db;
      _key = UniqueKey();
      _restoring = false;
    });
    if (message != null) {
      SchedulerBinding.instance.addPostFrameCallback((_) {
        rootMessengerKey.currentState
          ?..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(message)));
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_restoring) {
      return MaterialApp(
        theme: buildTheme(),
        home: const Scaffold(
          body: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(),
                SizedBox(height: 16),
                Text('Restaurando…'),
              ],
            ),
          ),
        ),
      );
    }
    return KeyedSubtree(
      key: _key,
      child: AppScope(
        db: appDb,
        prefs: widget.prefs,
        child: WorkoutScope(
          store: WorkoutStore(
            appDb,
            activeGymId: () => widget.prefs.activeGymId,
            refresh: widget.prefs,
          ),
          pickExercise: (context) => pickExercise(context, appDb),
          child: const GymLogApp(),
        ),
      ),
    );
  }
}
