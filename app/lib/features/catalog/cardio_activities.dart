import 'package:flutter/material.dart';

import '../../data/database.dart';
import '../../units.dart';
import 'catalog_data.dart' show fold;

/// Campos que admite una actividad de cardio al registrarla.
enum CardioField { duration, distance, laps, pace, steps, calories }

/// Definición estática de una actividad de cardio propia de la app.
class CardioActivity {
  const CardioActivity({
    required this.id,
    required this.nameEs,
    required this.nameEn,
    required this.focusEs,
    required this.focusEn,
    required this.figure,
    required this.icon,
    required this.met,
    required this.fields,
    this.pacePer100m = false,
    this.jumpsAsSteps = false,
  });

  /// Identificador estable guardado en `activity_logs.activity_id`.
  final String id;
  final String nameEs;
  final String nameEn;
  final String focusEs;
  final String focusEn;

  /// Nombre de la figura: `assets/figures/<figure>.webp` y `-thumb.webp`.
  final String figure;
  final IconData icon;

  /// Equivalente metabólico aproximado para estimar calorías (con 70 kg base).
  final double met;
  final Set<CardioField> fields;

  /// True en natación: ritmo en min/100 m en lugar de min/km o min/mi.
  final bool pacePer100m;

  /// True en saltar la cuerda: el campo `steps` representa saltos.
  final bool jumpsAsSteps;

  bool get hasDistance => fields.contains(CardioField.distance);
  bool get hasLaps => fields.contains(CardioField.laps);
  bool get hasPace => fields.contains(CardioField.pace);
  bool get hasSteps => fields.contains(CardioField.steps);
  bool get hasCalories => fields.contains(CardioField.calories);

  String nameFor(String lang) => lang == 'en' ? nameEn : nameEs;
  String focusFor(String lang) => lang == 'en' ? focusEn : focusEs;

  /// Subtítulo corto con las métricas principales (como en la pantalla 17).
  String metricsSubtitle(String lang) {
    final labels = <String>[];
    if (hasLaps) labels.add(lang == 'en' ? 'Laps' : 'Largos');
    if (hasDistance) labels.add(lang == 'en' ? 'Distance' : 'Distancia');
    if (hasSteps && jumpsAsSteps) {
      labels.add(lang == 'en' ? 'Jumps' : 'Saltos');
    }
    labels.add(lang == 'en' ? 'Duration' : 'Duración');
    if (hasPace && !hasLaps) labels.add(lang == 'en' ? 'Pace' : 'Ritmo');
    if (hasSteps && !jumpsAsSteps) {
      labels.add(lang == 'en' ? 'Steps' : 'Pasos');
    }
    return labels.join(' · ');
  }

  /// Estimación simple de calorías a partir de la duración (peso de referencia 70 kg).
  int estimateCalories(int durationSec, {double weightKg = 70}) {
    if (durationSec <= 0) return 0;
    return (met * weightKg * (durationSec / 3600.0)).round();
  }
}

/// Las 8 actividades de cardio empaquetadas en la app.
const cardioActivities = <CardioActivity>[
  CardioActivity(
    id: 'walk',
    nameEs: 'Caminar',
    nameEn: 'Walk',
    focusEs: 'Piernas',
    focusEn: 'Legs',
    figure: 'caminar',
    icon: Icons.directions_walk,
    met: 3.5,
    fields: {
      CardioField.duration,
      CardioField.distance,
      CardioField.steps,
      CardioField.calories,
    },
  ),
  CardioActivity(
    id: 'run',
    nameEs: 'Correr',
    nameEn: 'Run',
    focusEs: 'Piernas · Resistencia',
    focusEn: 'Legs · Endurance',
    figure: 'correr',
    icon: Icons.directions_run,
    met: 9.0,
    fields: {
      CardioField.duration,
      CardioField.distance,
      CardioField.pace,
      CardioField.calories,
    },
  ),
  CardioActivity(
    id: 'swim',
    nameEs: 'Nadar',
    nameEn: 'Swim',
    focusEs: 'Cuerpo completo',
    focusEn: 'Full body',
    figure: 'natacion',
    icon: Icons.pool,
    met: 7.0,
    fields: {
      CardioField.duration,
      CardioField.distance,
      CardioField.laps,
      CardioField.pace,
      CardioField.calories,
    },
    pacePer100m: true,
  ),
  CardioActivity(
    id: 'bike',
    nameEs: 'Bicicleta',
    nameEn: 'Cycling',
    focusEs: 'Piernas',
    focusEn: 'Legs',
    figure: 'bicicleta',
    icon: Icons.directions_bike,
    met: 7.5,
    fields: {
      CardioField.duration,
      CardioField.distance,
      CardioField.pace,
      CardioField.calories,
    },
  ),
  CardioActivity(
    id: 'row',
    nameEs: 'Remo',
    nameEn: 'Rowing',
    focusEs: 'Cuerpo completo',
    focusEn: 'Full body',
    figure: 'remo-ergometro',
    icon: Icons.rowing,
    met: 7.0,
    fields: {
      CardioField.duration,
      CardioField.distance,
      CardioField.pace,
      CardioField.calories,
    },
  ),
  CardioActivity(
    id: 'jump_rope',
    nameEs: 'Saltar la cuerda',
    nameEn: 'Jump rope',
    focusEs: 'Cuerpo completo',
    focusEn: 'Full body',
    figure: 'cuerda',
    icon: Icons.sports_gymnastics,
    met: 10.0,
    fields: {
      CardioField.duration,
      CardioField.steps,
      CardioField.calories,
    },
    jumpsAsSteps: true,
  ),
  CardioActivity(
    id: 'hike',
    nameEs: 'Senderismo',
    nameEn: 'Hiking',
    focusEs: 'Piernas · Resistencia',
    focusEn: 'Legs · Endurance',
    figure: 'senderismo',
    icon: Icons.terrain,
    met: 6.0,
    fields: {
      CardioField.duration,
      CardioField.distance,
      CardioField.steps,
      CardioField.calories,
    },
  ),
  CardioActivity(
    id: 'elliptical',
    nameEs: 'Elíptica',
    nameEn: 'Elliptical',
    focusEs: 'Cuerpo completo',
    focusEn: 'Full body',
    figure: 'eliptica',
    icon: Icons.directions_run,
    met: 5.5,
    fields: {
      CardioField.duration,
      CardioField.distance,
      CardioField.pace,
      CardioField.calories,
    },
  ),
];

final _byId = {for (final a in cardioActivities) a.id: a};

CardioActivity? cardioActivityById(String id) => _byId[id];

/// Nombre visible de una actividad registrada; si el id es desconocido, lo devuelve tal cual.
String cardioActivityName(String id, {String lang = 'es'}) =>
    cardioActivityById(id)?.nameFor(lang) ?? id;

/// Filtra actividades de cardio por búsqueda sin acentos ni mayúsculas (en es y en).
List<CardioActivity> filterCardioActivities(String query) {
  final q = fold(query);
  if (q.isEmpty) return cardioActivities;
  final words = q.split(RegExp(r'\s+'));
  return [
    for (final a in cardioActivities)
      if (words.every(
        (w) => fold('${a.nameEs} ${a.nameEn} ${a.focusEs} ${a.focusEn}')
            .contains(w),
      ))
        a,
  ];
}

/// Resumen compacto de un registro de cardio para historial y reportes.
String formatActivitySummary(
  ActivityLog log, {
  required WeightUnit unit,
  String lang = 'es',
}) {
  final activity = cardioActivityById(log.activityId);
  final parts = <String>[formatDuration(log.durationSec)];
  if (log.distanceM != null && log.distanceM! > 0) {
    parts.add(formatDistance(log.distanceM, unit));
  }
  if (log.laps != null && log.laps! > 0) {
    parts.add(
      lang == 'en' ? '${log.laps} laps' : '${log.laps} largos',
    );
  }
  if (log.steps != null && log.steps! > 0) {
    final isJumps = activity?.jumpsAsSteps ?? false;
    parts.add(
      lang == 'en'
          ? '${log.steps} ${isJumps ? 'jumps' : 'steps'}'
          : '${log.steps} ${isJumps ? 'saltos' : 'pasos'}',
    );
  }
  if (log.caloriesKcal != null && log.caloriesKcal! > 0) {
    parts.add('${log.caloriesKcal} kcal');
  }
  return parts.join(' · ');
}

/// Indica si un ejercicio del catálogo corresponde a flexibilidad/estiramiento.
bool isFlexibilityExercise(Exercise e) {
  final lower = e.name.toLowerCase();
  if (e.equipment == 'foam roll') return true;
  if (lower.contains('stretch') || lower.contains('-smr')) return true;
  return false;
}
