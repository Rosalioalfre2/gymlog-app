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
}

class SetEntries extends Table {
  @override
  String get tableName => 'set_entry';
  IntColumn get id => integer().autoIncrement()();
  IntColumn get workoutExerciseId =>
      integer().references(WorkoutExercises, #id, onDelete: KeyAction.cascade)();
  IntColumn get idx => integer()();
  IntColumn get reps => integer()();
  // Null en ejercicios sin peso (peso corporal).
  RealColumn get weightKg => real().nullable()();
  RealColumn get enteredWeight => real().nullable()();
  TextColumn get enteredUnit => textEnum<WeightUnit>().nullable()();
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

@DriftDatabase(
    tables: [Gyms, Exercises, Workouts, WorkoutExercises, SetEntries, Profiles])
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e);

  static Future<AppDatabase> open() async {
    final dir = await getApplicationDocumentsDirectory();
    return AppDatabase(NativeDatabase.createInBackground(
        File('${dir.path}/gymlog.sqlite')));
  }

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) => m.createAll(),
        // Agregar aquí un `if (from < N)` por cada subida de schemaVersion.
        onUpgrade: (m, from, to) async {
          if (from < 2) {
            await m.addColumn(workouts, workouts.finishedAt);
            // Lo ya registrado antes de v2 cuenta como terminado.
            await customStatement(
                'UPDATE workout SET finished_at = date WHERE finished_at IS NULL');
          }
        },
        beforeOpen: (details) => customStatement('PRAGMA foreign_keys = ON'),
      );
}
