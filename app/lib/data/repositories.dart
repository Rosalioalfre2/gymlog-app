import 'package:drift/drift.dart';

import '../units.dart';
import 'database.dart';

class GymRepository {
  GymRepository(this.db);
  final AppDatabase db;

  Future<int> add(String name, WeightUnit unit) =>
      db.into(db.gyms).insert(GymsCompanion.insert(name: name, unit: unit));

  Future<List<Gym>> all() => db.select(db.gyms).get();

  Future<Gym?> byId(int id) =>
      (db.select(db.gyms)..where((g) => g.id.equals(id))).getSingleOrNull();

  Future<void> setUnit(int id, WeightUnit unit) => (db.update(
    db.gyms,
  )..where((g) => g.id.equals(id))).write(GymsCompanion(unit: Value(unit)));
}

class ExerciseRepository {
  ExerciseRepository(this.db);
  final AppDatabase db;

  Future<int> add(ExercisesCompanion e) => db.into(db.exercises).insert(e);

  /// `%` y `_` del usuario se buscan literalmente.
  Future<List<Exercise>> search(String query) =>
      (db.select(db.exercises)
            ..where(
              (e) => e.name.like(
                '%${query.replaceAllMapped(RegExp(r'[\\%_]'), (m) => '\\${m[0]}')}%',
                escapeChar: r'\',
              ),
            )
            ..orderBy([(e) => OrderingTerm.asc(e.name)]))
          .get();
}

class WorkoutRepository {
  WorkoutRepository(this.db);
  final AppDatabase db;

  Future<int> add(DateTime date, TimeSlot slot, int gymId, {String? notes}) =>
      db
          .into(db.workouts)
          .insert(
            WorkoutsCompanion.insert(
              date: date,
              timeSlot: slot,
              gymId: gymId,
              notes: Value(notes),
            ),
          );

  Future<List<Workout>> recent({int limit = 20}) =>
      (db.select(db.workouts)
            ..orderBy([(w) => OrderingTerm.desc(w.date)])
            ..limit(limit))
          .get();

  Future<int> addExercise(int workoutId, int exerciseId, int position) => db
      .into(db.workoutExercises)
      .insert(
        WorkoutExercisesCompanion.insert(
          workoutId: workoutId,
          exerciseId: exerciseId,
          position: position,
        ),
      );

  Future<List<WorkoutExercise>> exercisesOf(int workoutId) =>
      (db.select(db.workoutExercises)
            ..where((x) => x.workoutId.equals(workoutId))
            ..orderBy([(x) => OrderingTerm.asc(x.position)]))
          .get();
}

class SetRepository {
  SetRepository(this.db);
  final AppDatabase db;

  /// [weight] null = ejercicio sin peso.
  Future<int> add(
    int workoutExerciseId,
    int idx,
    int reps, [
    EnteredWeight? weight,
  ]) => db
      .into(db.setEntries)
      .insert(
        SetEntriesCompanion.insert(
          workoutExerciseId: workoutExerciseId,
          idx: idx,
          reps: reps,
          weightKg: Value(weight?.kg),
          enteredWeight: Value(weight?.value),
          enteredUnit: Value(weight?.unit),
        ),
      );

  Future<List<SetEntry>> of(int workoutExerciseId) =>
      (db.select(db.setEntries)
            ..where((s) => s.workoutExerciseId.equals(workoutExerciseId))
            ..orderBy([(s) => OrderingTerm.asc(s.idx)]))
          .get();
}

class ProfileRepository {
  ProfileRepository(this.db);
  final AppDatabase db;

  Future<Profile?> get() =>
      (db.select(db.profiles)..where((p) => p.id.equals(1))).getSingleOrNull();

  Future<void> save(String name, {String? photoPath}) => db
      .into(db.profiles)
      .insertOnConflictUpdate(
        ProfilesCompanion.insert(
          id: const Value(1),
          name: name,
          photoPath: Value(photoPath),
        ),
      );
}
