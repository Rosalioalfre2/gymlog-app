import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymlog/app.dart';
import 'package:gymlog/app_root.dart';
import 'package:gymlog/data/database.dart';
import 'package:gymlog/features/backup/backup_service.dart';
import 'package:gymlog/features/settings/app_prefs.dart';
import 'package:gymlog/features/workout/workout_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Spy extends AppDatabase {
  _Spy() : super(NativeDatabase.memory());
  bool closed = false;
  @override
  Future<void> close() {
    closed = true;
    return super.close();
  }
}

void main() {
  late AppPrefs prefs;

  setUp(() async {
    SharedPreferences.setMockInitialValues({'language': 'es'});
    prefs = await AppPrefs.load();
    appDb = AppDatabase(NativeDatabase.memory());
  });

  Future<void> pumpRoot(
    WidgetTester t,
    Future<AppDatabase> Function() open,
  ) async {
    await t.pumpWidget(AppRoot(prefs: prefs, openDatabase: open));
    await t.pump(const Duration(milliseconds: 100));
  }

  testWidgets('reopen sin AppRoot montado lanza BackupException legible', (
    t,
  ) async {
    await expectLater(AppRoot.reopen(), throwsA(isA<BackupException>()));
    await expectLater(AppRoot.suspend(), throwsA(isA<BackupException>()));
  });

  testWidgets(
    'suspend muestra Restaurando…; reopen reconstruye y avisa con SnackBar',
    (t) async {
      final fresh = _Spy();
      await pumpRoot(t, () async => fresh);
      expect(find.text('Restaurando…'), findsNothing);

      final s = AppRoot.suspend();
      await t.pump();
      await s;
      await t.pump();
      expect(find.text('Restaurando…'), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);

      final r = AppRoot.reopen('Datos restaurados');
      await t.pump(const Duration(milliseconds: 100));
      await r;
      await t.pump(const Duration(milliseconds: 500));
      expect(appDb, same(fresh));
      expect(find.text('Restaurando…'), findsNothing);
      expect(find.text('Datos restaurados'), findsOneWidget);
      await t.pumpWidget(const SizedBox());
    },
  );

  testWidgets('si AppRoot se desmonta mientras abre, cierra la base nueva', (
    t,
  ) async {
    final fresh = _Spy();
    final gate = Completer<AppDatabase>();
    await pumpRoot(t, () => gate.future);
    final r = AppRoot.reopen();
    await t.pumpWidget(const SizedBox());
    gate.complete(fresh);
    await r;
    expect(fresh.closed, isTrue);
  });

  test('WorkoutStore.dispose quita el listener de refresh', () async {
    final notifier = ValueNotifier<int>(0);
    final db = AppDatabase(NativeDatabase.memory());
    final store = WorkoutStore(db, refresh: notifier);
    var hits = 0;
    store.changes.addListener(() => hits++);
    notifier.value++;
    expect(hits, 1);

    store.dispose();
    // Si el listener siguiera pegado, notificar lanzaría error sobre changes
    // ya desechado.
    expect(() => notifier.value++, returnsNormally);
    expect(hits, 1);
    await db.close();
  });

  testWidgets('reopen desecha el WorkoutStore anterior sin fugas en prefs', (
    t,
  ) async {
    final fresh = _Spy();
    await pumpRoot(t, () async => fresh);
    final r = AppRoot.reopen();
    await t.pump(const Duration(milliseconds: 100));
    await r;
    await t.pump();
    // Cambiar prefs después de recrear el store no debe lanzar ni fallar.
    await prefs.setActiveGymId(42);
    await t.pump();
    await t.pumpWidget(const SizedBox());
    await prefs.setActiveGymId(43);
  });
}
