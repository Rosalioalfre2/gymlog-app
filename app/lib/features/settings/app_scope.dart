import 'package:flutter/widgets.dart';

import '../../data/database.dart';
import 'app_prefs.dart';

/// Entrega la base y las preferencias a las pantallas sin paquetes extra.
class AppScope extends InheritedWidget {
  const AppScope({
    super.key,
    required this.db,
    required this.prefs,
    required super.child,
  });

  final AppDatabase db;
  final AppPrefs prefs;

  static AppScope of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!;

  static AppScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>();

  @override
  bool updateShouldNotify(AppScope old) => db != old.db || prefs != old.prefs;
}
