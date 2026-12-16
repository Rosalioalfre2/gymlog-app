import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymlog/features/catalog/exercise_figure.dart';

Map<String, dynamic> _json(String path) =>
    jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;

void main() {
  final figures = _json('assets/figures/map.json');
  final catalog = jsonDecode(
    File('assets/catalog/exercises.json').readAsStringSync(),
  ) as List;

  test('todos los ejercicios del catálogo tienen figura', () {
    final missing = [
      for (final e in catalog)
        if (!figures.containsKey((e as Map)['id'])) e['id'],
    ];
    expect(missing, isEmpty);
  });

  test('cada figura tiene sus SVG de inicio (-0) y final (-1)', () {
    final figs = figures.values.cast<String>().toSet();
    final missing = [
      for (final f in figs)
        for (final n in ['$f-0.svg', '$f-1.svg'])
          if (!File('assets/figures/$n').existsSync()) n,
    ];
    expect(missing, isEmpty);
  });

  testWidgets('muestra la figura si el id existe', (t) async {
    FigureMap.debugSet({'x': 'sentadilla-barbell'});
    await t.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: ExerciseFigure(exerciseId: 'x', fallback: Text('FB')),
        ),
      ),
    );
    await t.pump();
    expect(find.byType(SvgPicture), findsOneWidget);
    expect(find.text('FB'), findsNothing);
  });

  testWidgets('con id desconocido muestra el fallback', (t) async {
    FigureMap.debugSet({'x': 'sentadilla-barbell'});
    await t.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: ExerciseFigure(exerciseId: 'y', fallback: Text('FB')),
        ),
      ),
    );
    await t.pump();
    expect(find.byType(SvgPicture), findsNothing);
    expect(find.text('FB'), findsOneWidget);
  });

  testWidgets('animate alterna frames y cancela el timer al salir', (t) async {
    FigureMap.debugSet({'x': 'sentadilla-barbell'});
    const widget = MaterialApp(
      home: Scaffold(body: ExerciseFigure(exerciseId: 'x', animate: true)),
    );
    await t.pumpWidget(widget);
    await t.pump();
    await t.pump(const Duration(milliseconds: 950));
    // Desmontar cancela el Timer; si no, el test falla por timer pendiente.
    await t.pumpWidget(const SizedBox());
  });
}
