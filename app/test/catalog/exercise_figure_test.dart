import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymlog/features/catalog/cardio_activities.dart';
import 'package:gymlog/features/catalog/exercise_figure.dart';

Map<String, dynamic> _json(String path) =>
    jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;

void main() {
  final figures = _json('assets/figures/map.json');
  final catalog = jsonDecode(
    File('assets/catalog/exercises.json').readAsStringSync(),
  ) as List;
  final squat = figures['Barbell_Squat'] as String;

  Widget host(String id, {bool animate = false, bool still = false}) =>
      MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: still),
          child: Scaffold(
            body: ExerciseFigure(
              exerciseId: id,
              animate: animate,
              fallback: const Text('FB'),
            ),
          ),
        ),
      );

  /// La decodificación de la animación es asíncrona de verdad.
  Future<void> waitFrames(WidgetTester t) async {
    for (var i = 0; i < 200 && find.byType(Image).evaluate().isNotEmpty; i++) {
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await t.pump();
    }
  }

  RawImage shown(WidgetTester t) => t.widget<RawImage>(find.byType(RawImage));

  test('todos los ejercicios del catálogo tienen figura', () {
    final missing = [
      for (final e in catalog)
        if (!figures.containsKey((e as Map)['id'])) e['id'],
    ];
    expect(missing, isEmpty);
  });

  test('cada figura tiene su animación y su miniatura', () {
    final names = {
      ...figures.values.cast<String>(),
      for (final a in cardioActivities) a.figure,
    };
    final missing = [
      for (final f in names)
        for (final n in ['$f.webp', '$f-thumb.webp'])
          if (!File('assets/figures/$n').existsSync()) n,
    ];
    expect(missing, isEmpty);
  });

  testWidgets('muestra la miniatura si el id existe', (t) async {
    FigureMap.debugSet({'x': squat});
    await t.pumpWidget(host('x'));
    await t.pump();
    expect(
      t.widget<Image>(find.byType(Image)).image,
      AssetImage('assets/figures/$squat-thumb.webp'),
    );
    expect(find.text('FB'), findsNothing);
  });

  testWidgets('con id desconocido muestra el fallback', (t) async {
    FigureMap.debugSet({'x': squat});
    await t.pumpWidget(host('y'));
    await t.pump();
    expect(find.byType(Image), findsNothing);
    expect(find.text('FB'), findsOneWidget);
  });

  testWidgets('animate avanza los cuadros y no deja timers al salir', (
    t,
  ) async {
    FigureMap.debugSet({'x': squat});
    await t.pumpWidget(host('x', animate: true));
    await t.pump();
    await waitFrames(t);
    final first = shown(t).image!;
    await t.pump(const Duration(seconds: 1));
    expect(shown(t).image!.isCloneOf(first), isFalse);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('con las animaciones desactivadas queda quieta', (t) async {
    FigureMap.debugSet({'x': squat});
    await t.pumpWidget(host('x', animate: true, still: true));
    await t.pump();
    await waitFrames(t);
    final first = shown(t).image!;
    await t.pump(const Duration(seconds: 2));
    expect(shown(t).image!.isCloneOf(first), isTrue);
  });
}
