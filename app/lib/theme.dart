import 'package:flutter/material.dart';

class GymColors {
  static const fondo = Color(0xFF0B0D10);
  static const tarjeta = Color(0xFF151A20);
  static const tarjeta2 = Color(0xFF1E252D);
  static const texto = Color(0xFFF2F5F7);
  static const textoTenue = Color(0xFF8A96A3);
  static const acento = Color(0xFFC6F432);
  static const sobreAcento = Color(0xFF0B0D10);
}

ThemeData buildTheme() {
  const scheme = ColorScheme.dark(
    surface: GymColors.fondo,
    onSurface: GymColors.texto,
    primary: GymColors.acento,
    onPrimary: GymColors.sobreAcento,
    secondary: GymColors.acento,
    onSecondary: GymColors.sobreAcento,
    surfaceContainer: GymColors.tarjeta,
    surfaceContainerHigh: GymColors.tarjeta2,
    onSurfaceVariant: GymColors.textoTenue,
    error: Color(0xFFFF9C9C), // ≥4.5:1 sobre la tarjeta
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: GymColors.fondo,
    cardColor: GymColors.tarjeta,
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: GymColors.tarjeta,
      indicatorColor: GymColors.acento,
      iconTheme: WidgetStateProperty.resolveWith(
        (s) => IconThemeData(
          color: s.contains(WidgetState.selected)
              ? GymColors.sobreAcento
              : GymColors.textoTenue,
        ),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (s) => TextStyle(
          fontSize: 12,
          color: s.contains(WidgetState.selected)
              ? GymColors.texto
              : GymColors.textoTenue,
        ),
      ),
    ),
  );
}
