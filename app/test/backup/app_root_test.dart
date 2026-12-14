import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymlog/app.dart';
import 'package:gymlog/app_root.dart';
import 'package:gymlog/data/database.dart';
import 'package:gymlog/features/backup/backup_service.dart';
import 'package:gymlog/features/settings/app_prefs.dart';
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
    SharedPreferences.setMockInitialValues({});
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
}
