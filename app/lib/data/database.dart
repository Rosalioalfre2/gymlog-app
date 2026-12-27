import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path_provider/path_provider.dart';

import '../units.dart';

part 'database.g.dart';

enum ExerciseKind { machine, freeWeight, cable, bodyweight }

enum ExerciseSource { catalog, custom }

enum TimeSlot { madrugada, manana, tarde, noche }

class Gyms extends Table {
  @override
  String get tableName => 'gym';
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  TextColumn get unit => textEnum<WeightUnit>()();
}

class Exercises extends Table {
  @override
  String get tableName => 'exercise';
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  TextColumn get kind => textEnum<ExerciseKind>()();
  TextColumn get equipment => text().nullable()();
  TextColumn get primaryMuscles => text().withDefault(const Constant(''))();
  TextColumn get secondaryMuscles => text().withDefault(const Constant(''))();
  TextColumn get image => text().nullable()();
  TextColumn get source => textEnum<ExerciseSource>()();
  IntColumn get gymId => integer().nullable().references(Gyms, #id)();
}

class ExercisePhotos extends Table {
  @override
  String get tableName => 'exercise_photos';
  IntColumn get id => integer().autoIncrement()();
  IntColumn get exerciseId =>
      integer().references(Exercises, #id, onDelete: KeyAction.cascade)();
  TextColumn get path => text()();
  IntColumn get position => integer()();
}

class Workouts extends Table {
  @override
  String get tableName => 'workout';
  IntColumn get id => integer().autoIncrement()();
  DateTimeColumn get date => dateTime()();
  TextColumn get timeSlot => textEnum<TimeSlot>()();
  IntColumn get gymId => integer().references(Gyms, #id)();
  TextColumn get notes => text().nullable()();
  // Null = entrenamiento en curso (se ofrece continuarlo al reabrir la app).
  DateTimeColumn get finishedAt => dateTime().nullable()();
}

class WorkoutExercises extends Table {
  @override
  String get tableName => 'workout_exercise';
  IntColumn get id => integer().autoIncrement()();
  IntColumn get workoutId =>
      integer().references(Workouts, #id, onDelete: KeyAction.cascade)();
  IntColumn get exerciseId => integer().references(Exercises, #id)();
  IntColumn get position => integer()();
  TextColumn get notes => text().nullable()();
}

class SetEntries extends Table {
  @override
  String get tableName => 'set_entry';
  IntColumn get id => integer().autoIncrement()();
  IntColumn get workoutExerciseId => integer().references(
    WorkoutExercises,
    #id,
    onDelete: KeyAction.cascade,
  )();
  IntColumn get idx => integer()();
  IntColumn get reps => integer()();
  // Null en ejercicios sin peso (peso corporal).
  RealColumn get weightKg => real().nullable()();
  RealColumn get enteredWeight => real().nullable()();
  TextColumn get enteredUnit => textEnum<WeightUnit>().nullable()();
}

/// Rutina: lista de ejercicios con nombre para empezar un entreno.
class Routines extends Table {
  @override
  String get tableName => 'routine';
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
}

class RoutineExercises extends Table {
  @override
  String get tableName => 'routine_exercise';
  IntColumn get id => integer().autoIncrement()();
  IntColumn get routineId =>
      integer().references(Routines, #id, onDelete: KeyAction.cascade)();
  IntColumn get exerciseId =>
      integer().references(Exercises, #id, onDelete: KeyAction.cascade)();
  IntColumn get position => integer()();
}

class Profiles extends Table {
  @override
  String get tableName => 'profile';
  IntColumn get id => integer()();
  TextColumn get name => text()();
  TextColumn get photoPath => text().nullable()();
  @override
  Set<Column> get primaryKey => {id};
}

class ActivityLogs extends Table {
  @override
  String get tableName => 'activity_logs';
  IntColumn get id => integer().autoIncrement()();
  DateTimeColumn get day => dateTime()();
  TextColumn get activityId => text()();
  IntColumn get durationSec => integer()();
  RealColumn get distanceM => real().nullable()();
  IntColumn get laps => integer().nullable()();
  IntColumn get steps => integer().nullable()();
  IntColumn get caloriesKcal => integer().nullable()();
  DateTimeColumn get createdAt => dateTime()();
}

/// Medidas corporales por fecha.
/// Guarda siempre los valores canónicos (kg y cm) junto con los valores y
/// unidades tal como se ingresaron (regla 5).
class BodyMeasurements extends Table {
  @override
  String get tableName => 'body_measurements';
  IntColumn get id => integer().autoIncrement()();
  DateTimeColumn get day => dateTime()();

  // Peso (canónico en kg + valor y unidad ingresados).
  RealColumn get weightKg => real().nullable()();
  RealColumn get enteredWeight => real().nullable()();
  TextColumn get enteredWeightUnit => textEnum<WeightUnit>().nullable()();

  // Circunferencias canónicas en cm (todas nullable).
  RealColumn get waistCm => real().nullable()();
  RealColumn get chestCm => real().nullable()();
  RealColumn get armCm => real().nullable()();
  RealColumn get stomachCm => real().nullable()();
  RealColumn get hipCm => real().nullable()();
  RealColumn get thighCm => real().nullable()();
  RealColumn get calfCm => real().nullable()();

  // Valores y unidad tal como se ingresaron (cm o in).
  RealColumn get enteredWaist => real().nullable()();
  RealColumn get enteredChest => real().nullable()();
  RealColumn get enteredArm => real().nullable()();
  RealColumn get enteredStomach => real().nullable()();
  RealColumn get enteredHip => real().nullable()();
  RealColumn get enteredThigh => real().nullable()();
  RealColumn get enteredCalf => real().nullable()();
  TextColumn get enteredLengthUnit => textEnum<MeasurementUnit>().nullable()();
}

@DriftDatabase(
  tables: [
    Gyms,
    Exercises,
    ExercisePhotos,
    Workouts,
    WorkoutExercises,
    SetEntries,
    Profiles,
    ActivityLogs,
    BodyMeasurements,
    Routines,
    RoutineExercises,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e);

  static Future<AppDatabase> open() async {
    final dir = await getApplicationDocumentsDirectory();
    return AppDatabase(
      NativeDatabase.createInBackground(File('${dir.path}/gymlog.sqlite')),
    );
  }

  @override
  int get schemaVersion => 7;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    // Agregar aquí un `if (from < N)` por cada subida de schemaVersion.
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        await m.addColumn(workouts, workouts.finishedAt);
        // Lo ya registrado antes de v2 cuenta como terminado.
        await customStatement(
          'UPDATE workout SET finished_at = date WHERE finished_at IS NULL',
        );
      }
      if (from < 3) {
        await m.createTable(exercisePhotos);
        // Conserva la foto previa de cada ejercicio como portada (posición 0).
        await customStatement(
          'INSERT INTO exercise_photos (exercise_id, path, position) '
          "SELECT id, image, 0 FROM exercise WHERE image IS NOT NULL AND image != ''",
        );
      }
      if (from < 4) {
        await m.createTable(activityLogs);
      }
      if (from < 5) {
        await m.createTable(bodyMeasurements);
      }
      if (from < 6) {
        await m.addColumn(workoutExercises, workoutExercises.notes);
      }
      if (from < 7) {
        await m.createTable(routines);
        await m.createTable(routineExercises);
      }
    },
    beforeOpen: (details) => customStatement('PRAGMA foreign_keys = ON'),
  );
}
