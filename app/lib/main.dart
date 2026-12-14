import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';

import 'app.dart';
import 'app_root.dart';
import 'data/database.dart';
import 'features/backup/backup_service.dart';
import 'features/catalog/catalog_data.dart';
import 'features/settings/app_prefs.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await recoverInterruptedRestore(await getApplicationDocumentsDirectory());
  appDb = await AppDatabase.open();
  final prefs = await AppPrefs.load();
  await ensureCatalogLoaded(appDb);
  runApp(AppRoot(prefs: prefs));
}
