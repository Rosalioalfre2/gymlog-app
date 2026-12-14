import 'package:flutter/material.dart';

import 'app.dart';
import 'data/database.dart';
import 'features/catalog/catalog_data.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  appDb = await AppDatabase.open();
  await ensureCatalogLoaded(appDb);
  runApp(const GymLogApp());
}
