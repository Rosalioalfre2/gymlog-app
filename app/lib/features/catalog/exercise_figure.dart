import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Mapa id de ejercicio del catálogo -> figura (`assets/figures/map.json`).
/// Se lee del bundle una sola vez y se comparte entre todas las miniaturas.
abstract final class FigureMap {
  static Future<Map<String, String>>? _future;

  static Future<String?> figureFor(String exerciseId) async =>
      (await (_future ??= _load()))[exerciseId];

  /// Solo para pruebas: reemplaza el mapa cargado.
  @visibleForTesting
  static void debugSet(Map<String, String> map) => _future = Future.value(map);

  static Future<Map<String, String>> _load() async => Map<String, String>.from(
    jsonDecode(await rootBundle.loadString('assets/figures/map.json')) as Map,
  );
}

/// Figura del ejercicio (posición inicial y final). Con [animate] alterna
/// ambas cada 900 ms. Sin figura o si falla la carga, muestra [fallback].
class ExerciseFigure extends StatefulWidget {
  const ExerciseFigure({
    super.key,
    required this.exerciseId,
    this.size = 68,
    this.fallback,
    this.animate = false,
  });
  final String exerciseId;
  final double size;
  final Widget? fallback;
  final bool animate;

  @override
  State<ExerciseFigure> createState() => _ExerciseFigureState();
}

class _ExerciseFigureState extends State<ExerciseFigure> {
  Timer? _timer;
  int _frame = 0;

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  @override
  void didUpdateWidget(ExerciseFigure old) {
    super.didUpdateWidget(old);
    if (old.animate != widget.animate) _startTimer();
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = widget.animate
        ? Timer.periodic(
            const Duration(milliseconds: 900),
            (_) => setState(() => _frame = 1 - _frame),
          )
        : null;
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final fallback = widget.fallback ?? const SizedBox.shrink();
    return FutureBuilder<String?>(
      future: FigureMap.figureFor(widget.exerciseId),
      builder: (_, snap) {
        final fig = snap.data;
        if (fig == null) return fallback;
        return AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          child: SvgPicture.asset(
            'assets/figures/$fig-$_frame.svg',
            key: ValueKey('$fig-$_frame'),
            width: widget.size,
            height: widget.size,
            errorBuilder: (_, _, _) => fallback,
          ),
        );
      },
    );
  }
}
