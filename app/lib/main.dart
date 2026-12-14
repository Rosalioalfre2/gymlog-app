import 'package:flutter/material.dart';

import 'app.dart';
import 'data/database.dart';
import 'features/settings/app_prefs.dart';
import 'features/settings/app_scope.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final db = await AppDatabase.open();
  final prefs = await AppPrefs.load();
  runApp(AppScope(db: db, prefs: prefs, child: const GymLogApp()));
}
