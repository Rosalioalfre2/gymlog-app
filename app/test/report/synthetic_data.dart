import 'dart:math';

import 'package:drift/drift.dart';
import 'package:gymlog/data/database.dart';
import 'package:gymlog/features/report/report_logic.dart';
import 'package:gymlog/units.dart';

/// Datos sintéticos SOLO para pruebas: [days] días terminando en [end].
/// Devuelve las series por día que generó, para contrastar con la base.
Future<Map<DateTime, int>> seedSynthetic(
  AppDatabase db,
  DateTime end, {
  int days = 90,
  int seed = 7,
}) async {
  final rnd = Random(seed);
  final gym = await db
      .into(db.gyms)
      .insert(GymsCompanion.insert(name: 'Prueba', unit: WeightUnit.kg));
  const groups = ['Pierna', 'Pecho', 'Espalda', 'Brazo', 'Hombro', 'Core'];
  final exerciseIds = [
    for (final g in groups)
      await db
          .into(db.exercises)
          .insert(
            ExercisesCompanion.insert(
              name: 'Ejercicio $g',
              kind: ExerciseKind.machine,
              source: ExerciseSource.catalog,
              primaryMuscles: Value(g),
            ),
          ),
  ];
  final expected = <DateTime, int>{};
  await db.transaction(() async {
    for (var i = 0; i < days; i++) {
      final day = dateOnly(DateTime(end.year, end.month, end.day - i));
      if (rnd.nextDouble() < 0.4) continue; // día de descanso
      for (var w = 0; w < 1 + rnd.nextInt(2); w++) {
        final wid = await db
            .into(db.workouts)
            .insert(
              WorkoutsCompanion.insert(
                date: DateTime(day.year, day.month, day.day, 7 + w * 9),
                timeSlot: w == 0 ? TimeSlot.manana : TimeSlot.tarde,
                gymId: gym,
              ),
            );
        for (var p = 0; p < 2 + rnd.nextInt(3); p++) {
          final we = await db
              .into(db.workoutExercises)
              .insert(
                WorkoutExercisesCompanion.insert(
                  workoutId: wid,
                  exerciseId: exerciseIds[rnd.nextInt(groups.length)],
                  position: p,
                ),
              );
          final sets = 3 + rnd.nextInt(3);
          await db.batch(
            (b) => b.insertAll(db.setEntries, [
              for (var s = 0; s < sets; s++)
                SetEntriesCompanion.insert(
                  workoutExerciseId: we,
                  idx: s,
                  reps: 8 + rnd.nextInt(5),
                  weightKg: Value(20.0 + rnd.nextInt(80)),
                ),
            ]),
          );
          expected[day] = (expected[day] ?? 0) + sets;
        }
      }
    }
  });
  return expected;
}
