import 'package:shared_preferences/shared_preferences.dart';

import '../../units.dart';

enum SharePeriod {
  semana('Esta semana'),
  mes('Este mes'),
  noventaDias('Últimos 90 días');

  const SharePeriod(this.label);
  final String label;
}

enum ShareFormat {
  cuadrada('Cuadrada', 1),
  historia('Historia', 9 / 16);

  const ShareFormat(this.label, this.aspect);
  final String label;

  /// ancho / alto
  final double aspect;
}

class ShareRecord {
  const ShareRecord(this.ejercicio, this.pesoKg);
  final String ejercicio;

  /// kg canónico; null = ejercicio sin peso.
  final double? pesoKg;
}

class ShareMuscle {
  const ShareMuscle(this.grupo, this.porcentaje);
  final String grupo;
  final int porcentaje;
}

/// Lo único que puede salir en la tarjeta. Sin peso corporal ni notas.
class ShareData {
  const ShareData({
    required this.entrenos,
    required this.rachaDias,
    required this.seriesTotales,
    required this.niveles,
    required this.records,
    required this.musculos,
    required this.etiquetaPeriodo,
    this.nombre = '',
    this.fotoPath,
    this.gimnasio,
    this.unidad = WeightUnit.kg,
  });

  final int entrenos;
  final int rachaDias;
  final int seriesTotales;

  /// Nivel 0-3 por cada día del periodo, en orden cronológico.
  final List<int> niveles;

  /// Top 3.
  final List<ShareRecord> records;
  final List<ShareMuscle> musculos;
  final String etiquetaPeriodo;
  final String nombre;
  final String? fotoPath;
  final String? gimnasio;

  /// Unidad preferida para mostrar los récords.
  final WeightUnit unidad;

  bool get vacio => entrenos == 0;
}

abstract class ShareDataSource {
  Future<ShareData> load(SharePeriod period);
}

class ShareOptions {
  const ShareOptions({
    this.period = SharePeriod.mes,
    this.format = ShareFormat.cuadrada,
    this.calendario = true,
    this.racha = true,
    this.records = true,
    this.musculos = true,
    this.perfil = true,
    this.gimnasio = false,
  });

  final SharePeriod period;
  final ShareFormat format;
  final bool calendario, racha, records, musculos, perfil, gimnasio;

  ShareOptions copyWith({
    SharePeriod? period,
    ShareFormat? format,
    bool? calendario,
    bool? racha,
    bool? records,
    bool? musculos,
    bool? perfil,
    bool? gimnasio,
  }) => ShareOptions(
    period: period ?? this.period,
    format: format ?? this.format,
    calendario: calendario ?? this.calendario,
    racha: racha ?? this.racha,
    records: records ?? this.records,
    musculos: musculos ?? this.musculos,
    perfil: perfil ?? this.perfil,
    gimnasio: gimnasio ?? this.gimnasio,
  );

  static const _k = 'share.';

  static Future<ShareOptions> restore() async {
    final p = await SharedPreferences.getInstance();
    const d = ShareOptions();
    T pick<T>(List<T> all, String key, T def) {
      final i = p.getInt('$_k$key');
      return i != null && i >= 0 && i < all.length ? all[i] : def;
    }

    return ShareOptions(
      period: pick(SharePeriod.values, 'period', d.period),
      format: pick(ShareFormat.values, 'format', d.format),
      calendario: p.getBool('${_k}calendario') ?? d.calendario,
      racha: p.getBool('${_k}racha') ?? d.racha,
      records: p.getBool('${_k}records') ?? d.records,
      musculos: p.getBool('${_k}musculos') ?? d.musculos,
      perfil: p.getBool('${_k}perfil') ?? d.perfil,
      gimnasio: p.getBool('${_k}gimnasio') ?? d.gimnasio,
    );
  }

  Future<void> save() async {
    final p = await SharedPreferences.getInstance();
    await Future.wait([
      p.setInt('${_k}period', period.index),
      p.setInt('${_k}format', format.index),
      p.setBool('${_k}calendario', calendario),
      p.setBool('${_k}racha', racha),
      p.setBool('${_k}records', records),
      p.setBool('${_k}musculos', musculos),
      p.setBool('${_k}perfil', perfil),
      p.setBool('${_k}gimnasio', gimnasio),
    ]);
  }
}
