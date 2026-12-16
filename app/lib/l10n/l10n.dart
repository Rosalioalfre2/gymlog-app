import 'package:flutter/widgets.dart';

import 'app_localizations.dart';
import 'app_localizations_en.dart';
import 'app_localizations_es.dart';

export 'app_localizations.dart';

/// Devuelve las traducciones activas o español por defecto si no hay
/// [Localizations] en el árbol (p. ej. en pruebas aisladas de widgets).
AppLocalizations l10nOf(BuildContext context) =>
    AppLocalizations.of(context) ?? AppLocalizationsEs();

/// Código de idioma activo ('es' o 'en'). Coincide con [l10nOf] cuando no hay
/// [AppLocalizations] en el árbol (p. ej. pruebas aisladas con MaterialApp sin delegates).
String langOf(BuildContext context) =>
    AppLocalizations.of(context)?.localeName == 'en' ? 'en' : 'es';

/// Traducciones fuera de un BuildContext.
AppLocalizations l10nFor(String lang) =>
    lang == 'en' ? AppLocalizationsEn() : AppLocalizationsEs();
