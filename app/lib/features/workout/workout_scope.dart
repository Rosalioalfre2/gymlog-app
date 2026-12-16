import 'package:flutter/widgets.dart';

import 'workout_store.dart';

/// Entrega el store y el selector de ejercicio a las pantallas del feature.
class WorkoutScope extends InheritedWidget {
  const WorkoutScope({
    super.key,
    required this.store,
    required this.pickExercise,
    required super.child,
  });

  final WorkoutStore store;
  final ExercisePicker pickExercise;

  static WorkoutScope of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<WorkoutScope>()!;

  static WorkoutScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<WorkoutScope>();

  @override
  bool updateShouldNotify(WorkoutScope old) =>
      store != old.store || pickExercise != old.pickExercise;
}
