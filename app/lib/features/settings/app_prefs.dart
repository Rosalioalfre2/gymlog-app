import 'dart:ui' show Locale, PlatformDispatcher;

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../units.dart';

/// Idiomas soportados por la app.
const supportedLanguages = {'es', 'en'};

/// Preferencias del usuario: idioma, unidad preferida y gimnasio activo.
/// Viven en SharedPreferences (no en la base), así que el respaldo del
/// archivo SQLite no las incluye directamente (van en prefs.json del zip).
class AppPrefs extends ChangeNotifier {
  AppPrefs._(this._sp, this._defaultLanguage);
  final SharedPreferences _sp;
  final String _defaultLanguage;

  /// Para incluirlas en el respaldo.
  SharedPreferences get sharedPreferences => _sp;

  /// Resuelve el idioma inicial desde el idioma del sistema ('es' o 'en'; si no, 'es').
  static String resolveSystemLanguage([String? systemCode]) {
    final code = (systemCode ?? PlatformDispatcher.instance.locale.languageCode)
        .toLowerCase();
    return supportedLanguages.contains(code) ? code : 'es';
  }

  static Future<AppPrefs> load({String? systemLanguage}) async => AppPrefs._(
    await SharedPreferences.getInstance(),
    resolveSystemLanguage(systemLanguage),
  );

  /// Idioma activo ('es' o 'en').
  String get language {
    final saved = _sp.getString('language');
    if (saved != null && supportedLanguages.contains(saved)) return saved;
    return _defaultLanguage;
  }

  Locale get locale => Locale(language);

  WeightUnit get preferredUnit =>
      _sp.getString('preferred_unit') == 'lb' ? WeightUnit.lb : WeightUnit.kg;

  MeasurementUnit get measurementUnit =>
      measurementUnitFromCode(_sp.getString('measurement_unit'));

  /// Null = ninguno elegido todavía.
  int? get activeGymId => _sp.getInt('active_gym_id');

  Future<void> setLanguage(String code) async {
    final normalized = supportedLanguages.contains(code) ? code : 'es';
    await _sp.setString('language', normalized);
    notifyListeners();
  }

  Future<void> setPreferredUnit(WeightUnit u) async {
    await _sp.setString('preferred_unit', u.name);
    notifyListeners();
  }

  Future<void> setMeasurementUnit(MeasurementUnit u) async {
    await _sp.setString('measurement_unit', u.code);
    notifyListeners();
  }

  Future<void> setActiveGymId(int id) async {
    await _sp.setInt('active_gym_id', id);
    notifyListeners();
  }
}
