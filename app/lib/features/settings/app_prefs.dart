import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../units.dart';

/// Preferencias del usuario: unidad preferida y gimnasio activo.
/// Viven en SharedPreferences (no en la base), así que el respaldo del
/// archivo SQLite no las incluye.
class AppPrefs extends ChangeNotifier {
  AppPrefs._(this._sp);
  final SharedPreferences _sp;

  /// Para incluirlas en el respaldo.
  SharedPreferences get sharedPreferences => _sp;

  static Future<AppPrefs> load() async =>
      AppPrefs._(await SharedPreferences.getInstance());

  WeightUnit get preferredUnit =>
      _sp.getString('preferred_unit') == 'lb' ? WeightUnit.lb : WeightUnit.kg;

  /// Null = ninguno elegido todavía.
  int? get activeGymId => _sp.getInt('active_gym_id');

  Future<void> setPreferredUnit(WeightUnit u) async {
    await _sp.setString('preferred_unit', u.name);
    notifyListeners();
  }

  Future<void> setActiveGymId(int id) async {
    await _sp.setInt('active_gym_id', id);
    notifyListeners();
  }
}
