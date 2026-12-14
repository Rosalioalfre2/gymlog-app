import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:gymlog/features/share/share_card.dart';
import 'package:gymlog/features/share/share_data.dart';
import 'package:gymlog/features/share/share_image.dart';
import 'package:gymlog/features/share/share_screen.dart';
import 'package:gymlog/theme.dart';
import 'package:gymlog/units.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Falso con base en memoria: (día relativo a hoy, ejercicio, kg, series).
class MemorySource implements ShareDataSource {
  MemorySource(this.rows, this.today);
  final List<(int, String, double, int)> rows;
  final DateTime today;
  final loaded = <SharePeriod>[];

  @override
  Future<ShareData> load(SharePeriod period) async {
    loaded.add(period);
    final days = switch (period) {
      SharePeriod.semana => 7,
      SharePeriod.mes => 30,
      SharePeriod.noventaDias => 90,
    };
    final inside = rows.where((r) => r.$1 > -days && r.$1 <= 0).toList();
    final niveles = List.filled(days, 0);
    for (final r in inside) {
      final i = days - 1 + r.$1;
      niveles[i] = (niveles[i] + r.$4).clamp(0, 3);
    }
    final best = <String, double>{};
    for (final r in inside) {
      if (r.$3 > (best[r.$2] ?? 0)) best[r.$2] = r.$3;
    }
    final top = best.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return ShareData(
      entrenos: inside.map((r) => r.$1).toSet().length,
      rachaDias: 2,
      seriesTotales: inside.fold(0, (s, r) => s + r.$4),
      niveles: niveles,
      records: [for (final e in top.take(3)) ShareRecord(e.key, e.value)],
      musculos: const [
        ShareMuscle('Pierna', 40),
        ShareMuscle('Pecho', 25),
        ShareMuscle('Espalda', 20),
        ShareMuscle('Brazo', 15),
      ],
      etiquetaPeriodo: period.label,
      nombre: 'Carlos',
      gimnasio: 'Iron Gym',
    );
  }
}

final today = DateTime(2026, 12, 13);
final rows = [
  (0, 'Prensa', 120.0, 3),
  (-1, 'Press de pecho', 80.0, 2),
  (-2, 'Remo', 60.0, 1),
  (-3, 'Curl', 20.0, 1),
  (-10, 'Prensa', 130.0, 3),
  (-60, 'Peso muerto', 200.0, 3),
];

ShareData sample({String nombre = 'Carlos', int entrenos = 8}) => ShareData(
  entrenos: entrenos,
  rachaDias: 2,
  seriesTotales: 142,
  niveles: List.generate(30, (i) => i % 4),
  records: const [
    ShareRecord('Prensa de piernas', 120),
    ShareRecord('Press de pecho', 80),
    ShareRecord('Remo', null),
  ],
  musculos: const [
    ShareMuscle('Pierna', 40),
    ShareMuscle('Pecho', 25),
    ShareMuscle('Espalda', 20),
    ShareMuscle('Brazo', 15),
  ],
  etiquetaPeriodo: 'Diciembre 2026',
  nombre: nombre,
  gimnasio: 'Iron Gym',
  unidad: WeightUnit.lb,
);

Widget host(Widget child) => MaterialApp(
  theme: buildTheme(),
  home: Scaffold(body: SingleChildScrollView(child: child)),
);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('ShareCard', () {
    Future<void> pump(
      WidgetTester t,
      ShareOptions o, {
      ShareFormat f = ShareFormat.cuadrada,
      ShareData? d,
    }) async {
      await t.pumpWidget(
        host(ShareCard(data: d ?? sample(), options: o, format: f)),
      );
    }

    testWidgets('4 combinaciones calendario/récords', (t) async {
      await pump(t, const ShareOptions());
      expect(find.text('Récords'), findsOneWidget);
      expect(find.bySemanticsLabel('Calendario de calor'), findsOneWidget);
      expect(find.text('264.55 lb'), findsOneWidget); // 120 kg en lb
      expect(find.text('—'), findsOneWidget); // ejercicio sin peso

      await pump(t, const ShareOptions(calendario: false));
      expect(find.text('Récords'), findsOneWidget);
      expect(find.bySemanticsLabel('Calendario de calor'), findsNothing);
      // récords a todo el ancho: 2 columnas
      final w = t.getSize(find.text('Prensa de piernas')).width;
      expect(w, lessThanOrEqualTo(152));

      await pump(t, const ShareOptions(records: false));
      expect(find.text('Récords'), findsNothing);
      expect(find.bySemanticsLabel('Calendario de calor'), findsOneWidget);
      final cal = t.getSize(find.bySemanticsLabel('Calendario de calor'));
      expect(cal.width, greaterThan(150)); // centrado y grande

      await pump(t, const ShareOptions(calendario: false, records: false));
      expect(find.text('Récords'), findsNothing);
      expect(find.bySemanticsLabel('Calendario de calor'), findsNothing);
      expect(find.byType(LinearProgressIndicator), findsNWidgets(4));
      expect(find.text('40%'), findsOneWidget);
    });

    testWidgets('formato 1:1 vs 9:16', (t) async {
      await pump(t, const ShareOptions());
      expect(t.getSize(find.byType(ShareCard)), const Size(360, 360));
      await pump(t, const ShareOptions(), f: ShareFormat.historia);
      expect(t.getSize(find.byType(ShareCard)), const Size(360, 640));
    });

    testWidgets('nombre vacío sin foto, y sin perfil', (t) async {
      await pump(t, const ShareOptions(), d: sample(nombre: ''));
      expect(find.text('Diciembre 2026'), findsOneWidget);
      await pump(t, const ShareOptions(), d: sample(nombre: 'ana'));
      expect(find.text('A'), findsOneWidget);
      await pump(t, const ShareOptions(perfil: false));
      expect(find.text('Carlos'), findsNothing);
    });

    testWidgets('gimnasio solo si se activa', (t) async {
      await pump(t, const ShareOptions());
      expect(find.text('Iron Gym'), findsNothing);
      await pump(t, const ShareOptions(gimnasio: true));
      expect(find.text('Iron Gym'), findsOneWidget);
    });

    testWidgets('periodo de 90 días cabe sin desbordar', (t) async {
      final d = await MemorySource(rows, today).load(SharePeriod.noventaDias);
      await pump(t, const ShareOptions(), f: ShareFormat.cuadrada, d: d);
      expect(t.takeException(), isNull);
    });
  });

  group('datos en memoria', () {
    test('periodo y récords', () async {
      final s = MemorySource(rows, today);
      final sem = await s.load(SharePeriod.semana);
      expect(sem.entrenos, 4);
      expect(sem.records.map((r) => r.ejercicio), [
        'Prensa',
        'Press de pecho',
        'Remo',
      ]);
      expect(sem.records.first.pesoKg, 120);
      final mes = await s.load(SharePeriod.mes);
      expect(mes.records.first.pesoKg, 130);
      final tri = await s.load(SharePeriod.noventaDias);
      expect(tri.records.first.ejercicio, 'Peso muerto');
      expect(tri.niveles.length, 90);
    });
  });

  group('ShareScreen', () {
    Future<void> open(WidgetTester t, ShareDataSource s) async {
      await t.binding.setSurfaceSize(const Size(390, 1400));
      addTearDown(() => t.binding.setSurfaceSize(null));
      await t.pumpWidget(
        MaterialApp(
          theme: buildTheme(),
          home: ShareScreen(source: s),
        ),
      );
      await t.pumpAndSettle();
    }

    testWidgets('valores por defecto y texto de privacidad', (t) async {
      await open(t, MemorySource(rows, today));
      expect(
        find.text('Tu peso corporal y notas nunca se incluyen.'),
        findsOneWidget,
      );
      final sw = t.widgetList<SwitchListTile>(find.byType(SwitchListTile));
      expect(sw.map((s) => s.value), [true, true, true, true, true, false]);
      expect(
        t
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Compartir'),
            )
            .onPressed,
        isNotNull,
      );
    });

    testWidgets('chips con área táctil >= 48 y persistencia', (t) async {
      final src = MemorySource(rows, today);
      await open(t, src);
      final chip = find.ancestor(
        of: find.text('Esta semana'),
        matching: find.byType(InkWell),
      );
      expect(t.getSize(chip.first).height, greaterThanOrEqualTo(48));
      await t.tap(find.text('Esta semana'));
      await t.tap(find.text('Historia 9:16'));
      await t.tap(find.text('Nombre del gimnasio'));
      await t.pumpAndSettle();
      expect(src.loaded.last, SharePeriod.semana);
      final saved = await ShareOptions.restore();
      expect(saved.period, SharePeriod.semana);
      expect(saved.format, ShareFormat.historia);
      expect(saved.gimnasio, isTrue);
    });

    testWidgets('restaura última configuración', (t) async {
      SharedPreferences.setMockInitialValues({
        'share.period': 2,
        'share.calendario': false,
      });
      final src = MemorySource(rows, today);
      await open(t, src);
      expect(src.loaded, [SharePeriod.noventaDias]);
      final sw = t.widgetList<SwitchListTile>(find.byType(SwitchListTile));
      expect(sw.first.value, isFalse);
    });

    testWidgets('sin datos: pantalla 16, deshabilita compartir y guardar', (
      t,
    ) async {
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => ShareScreen(source: MemorySource([], today)),
          ),
          GoRoute(path: '/entreno/nuevo', builder: (_, _) => const Text('NUEVO')),
        ],
      );
      await t.binding.setSurfaceSize(const Size(390, 1000));
      addTearDown(() => t.binding.setSurfaceSize(null));
      await t.pumpWidget(
        MaterialApp.router(theme: buildTheme(), routerConfig: router),
      );
      await t.pumpAndSettle();
      expect(find.text('Aún no hay nada que compartir'), findsOneWidget);
      expect(find.byType(ShareCard), findsNothing);
      expect(
        t
            .widget<OutlinedButton>(
              find.widgetWithText(OutlinedButton, 'Guardar imagen'),
            )
            .onPressed,
        isNull,
      );
      await t.tap(find.text('Registrar entrenamiento'));
      await t.pumpAndSettle();
      expect(find.text('NUEVO'), findsOneWidget);
    });
  });

  group('PNG', () {
    for (final (f, alto) in [
      (ShareFormat.cuadrada, 1080),
      (ShareFormat.historia, 1920),
    ]) {
      testWidgets('${f.name}: firma y tamaño', (t) async {
        final key = GlobalKey();
        await t.pumpWidget(
          host(
            RepaintBoundary(
              key: key,
              child: ShareCard(
                data: sample(),
                options: const ShareOptions(),
                format: f,
              ),
            ),
          ),
        );
        final Uint8List png = (await t.runAsync(
          () => renderPng(
            key.currentContext!.findRenderObject()! as RenderRepaintBoundary,
          ),
        ))!;
        expect(png.sublist(0, 8), [137, 80, 78, 71, 13, 10, 26, 10]);
        final h = ByteData.sublistView(png);
        expect(h.getUint32(16), 1080);
        expect(h.getUint32(20), alto);
      });
    }
  });
}
