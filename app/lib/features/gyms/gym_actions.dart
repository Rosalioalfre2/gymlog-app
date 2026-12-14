import 'package:drift/drift.dart';

import '../../data/database.dart';
import '../../units.dart';

class GymEntry {
  const GymEntry(this.gym, this.workouts);
  final Gym gym;
  final int workouts;
}

/// Gimnasios con su número de entrenamientos (una sola consulta agrupada).
Future<List<GymEntry>> gymEntries(AppDatabase db) async {
  final count = db.workouts.id.count();
  final rows =
      await (db.select(db.gyms).join([
              leftOuterJoin(
                db.workouts,
                db.workouts.gymId.equalsExp(db.gyms.id),
              ),
            ])
            ..addColumns([count])
            ..groupBy([db.gyms.id])
            ..orderBy([OrderingTerm.asc(db.gyms.id)]))
          .get();
  return [
    for (final r in rows) GymEntry(r.readTable(db.gyms), r.read(count) ?? 0),
  ];
}

/// Solo cambia nombre y unidad: los pesos históricos están en kg canónico,
/// así que cambiar la unidad solo cambia cómo se muestran.
Future<void> updateGym(AppDatabase db, int id, String name, WeightUnit unit) =>
    (db.update(db.gyms)..where((g) => g.id.equals(id))).write(
      GymsCompanion(name: Value(name), unit: Value(unit)),
    );

/// Gimnasio activo: el guardado si existe; si no, el primero.
int? resolveActiveGym(List<Gym> gyms, int? stored) {
  if (gyms.isEmpty) return null;
  return gyms.any((g) => g.id == stored) ? stored : gyms.first.id;
}

/// Borra [id] y devuelve el id del gimnasio al que pasaron sus entrenamientos.
/// Nunca borra el último. Los entrenamientos se reasignan a [moveTo]
/// (sus pesos no cambian) y los ejercicios propios del gimnasio quedan sin gimnasio.
Future<void> deleteGym(AppDatabase db, int id, {required int moveTo}) async {
  if (id == moveTo) throw ArgumentError('moveTo debe ser otro gimnasio');
  await db.transaction(() async {
    final total = (await db.select(db.gyms).get()).length;
    if (total <= 1) throw StateError('No se puede borrar el último gimnasio');
    await (db.update(db.workouts)..where((w) => w.gymId.equals(id))).write(
      WorkoutsCompanion(gymId: Value(moveTo)),
    );
    await (db.update(db.exercises)..where((e) => e.gymId.equals(id))).write(
      const ExercisesCompanion(gymId: Value(null)),
    );
    await (db.delete(db.gyms)..where((g) => g.id.equals(id))).go();
  });
}
