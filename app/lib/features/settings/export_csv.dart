import 'dart:io';

import 'package:drift/drift.dart';
import 'package:share_plus/share_plus.dart';

import '../../data/database.dart';

const _header =
    'fecha,gimnasio,ejercicio,serie,repeticiones,peso_kg,peso_ingresado,unidad';

/// Celda CSV (RFC 4180): comillas si trae coma, comilla o salto de línea.
/// Un valor que empieza con = + - @ se prefija con ' para que Excel no lo
/// ejecute como fórmula (nombres de ejercicios propios son texto libre).
String csvCell(Object? v) {
  var s = v?.toString() ?? '';
  if (s.isNotEmpty && '=+-@\t\r'.contains(s[0]) && double.tryParse(s) == null) {
    s = "'$s";
  }
  return s.contains(RegExp('[",\n\r]')) ? '"${s.replaceAll('"', '""')}"' : s;
}

/// Una fila por serie de todos los entrenos. Los cardios y las medidas no
/// van aquí.
Future<String> buildWorkoutCsv(AppDatabase db) async {
  final rows = await db
      .customSelect(
        "SELECT strftime('%Y-%m-%d', w.date, 'unixepoch', 'localtime') AS d, "
        'g.name AS gym, e.name AS ex, s.idx AS idx, s.reps AS reps, '
        's.weight_kg AS kg, s.entered_weight AS ew, s.entered_unit AS eu '
        'FROM set_entry s '
        'JOIN workout_exercise we ON we.id = s.workout_exercise_id '
        'JOIN workout w ON w.id = we.workout_id '
        'JOIN gym g ON g.id = w.gym_id '
        'JOIN exercise e ON e.id = we.exercise_id '
        'ORDER BY w.date, we.position, s.idx',
        readsFrom: <ResultSetImplementation>{
          db.workouts,
          db.workoutExercises,
          db.setEntries,
          db.gyms,
          db.exercises,
        },
      )
      .get();
  final b = StringBuffer('$_header\r\n');
  for (final r in rows) {
    b.write(
      [
        r.read<String>('d'),
        r.read<String>('gym'),
        r.read<String>('ex'),
        r.read<int>('idx') + 1,
        r.read<int>('reps'),
        r.readNullable<double>('kg'),
        r.readNullable<double>('ew'),
        r.readNullable<String>('eu'),
      ].map(csvCell).join(','),
    );
    b.write('\r\n');
  }
  return b.toString();
}

/// Escribe el CSV en [dir] y abre la hoja de compartir.
Future<void> shareWorkoutCsv(AppDatabase db, Directory dir) async {
  final file = File('${dir.path}/gymlog-entrenos.csv');
  await file.writeAsString('\uFEFF${await buildWorkoutCsv(db)}');
  await SharePlus.instance.share(ShareParams(files: [XFile(file.path)]));
}
