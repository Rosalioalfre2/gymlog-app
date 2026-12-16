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
import 'l10n/l10n.dart';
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
  late WorkoutStore _store;

  WorkoutStore _createStore() => WorkoutStore(
    appDb,
    activeGymId: () => widget.prefs.activeGymId,
    refresh: widget.prefs,
  );

  @override
  void initState() {
    super.initState();
    AppRoot._state = this;
    _store = _createStore();
  }

  @override
  void didUpdateWidget(covariant AppRoot oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.prefs != widget.prefs) {
      final oldStore = _store;
      _store = _createStore();
      SchedulerBinding.instance.addPostFrameCallback((_) => oldStore.dispose());
    }
  }

  @override
  void dispose() {
    _store.dispose();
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
    final oldStore = _store;
    setState(() {
      appDb = db;
      _store = _createStore();
      _key = UniqueKey();
      _restoring = false;
    });
    SchedulerBinding.instance.addPostFrameCallback((_) => oldStore.dispose());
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
      final l10n = l10nFor(widget.prefs.language);
      return MaterialApp(
        theme: buildTheme(),
        locale: widget.prefs.locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CircularProgressIndicator(),
                const SizedBox(height: 16),
                Text(l10n.restoring),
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
          store: _store,
          pickExercise: (context) => pickExercise(context, appDb),
          child: const GymLogApp(),
        ),
      ),
    );
  }
}
