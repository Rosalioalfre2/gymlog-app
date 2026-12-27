import 'dart:async';
import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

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

/// Figura del ejercicio según su id de catálogo. Sin figura o si falla la
/// carga, muestra [fallback].
class ExerciseFigure extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final fallback = this.fallback ?? const SizedBox.shrink();
    return FutureBuilder<String?>(
      future: FigureMap.figureFor(exerciseId),
      builder: (_, snap) => snap.data == null
          ? fallback
          : FigureImage(
              snap.data!,
              size: size,
              animate: animate,
              fallback: fallback,
            ),
    );
  }
}

/// Dibujo de `assets/figures`: miniatura fija o, con [animate], el movimiento
/// completo. Los movimientos cíclicos se repiten; los demás van y vuelven.
/// Con las animaciones del sistema desactivadas queda en la posición final.
class FigureImage extends StatefulWidget {
  const FigureImage(
    this.figure, {
    super.key,
    required this.size,
    this.animate = false,
    this.fallback = const SizedBox.shrink(),
  });
  final String figure;
  final double size;
  final bool animate;
  final Widget fallback;

  @override
  State<FigureImage> createState() => _FigureImageState();
}

class _FigureImageState extends State<FigureImage> {
  /// Pausa en cada extremo de un movimiento de ida y vuelta.
  static const _hold = Duration(milliseconds: 500);

  List<ui.FrameInfo> _frames = const [];
  bool _cyclic = false;
  String? _loading;
  Timer? _timer;
  int _index = 0, _step = 1;

  bool get _moving =>
      !MediaQuery.disableAnimationsOf(context) &&
      TickerMode.valuesOf(context).enabled;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(FigureImage old) {
    super.didUpdateWidget(old);
    if (old.figure != widget.figure) _clear();
    if (old.figure != widget.figure || old.animate != widget.animate) _sync();
  }

  void _sync() {
    _timer?.cancel();
    if (!widget.animate) return;
    if (_frames.isEmpty) {
      _load();
    } else {
      _schedule();
    }
  }

  Future<void> _load() async {
    final figure = widget.figure;
    if (_loading == figure) return;
    _loading = figure;
    final frames = <ui.FrameInfo>[];
    try {
      final codec = await ui.instantiateImageCodecFromBuffer(
        await rootBundle.loadBuffer('assets/figures/$figure.webp'),
      );
      for (var i = 0; i < codec.frameCount; i++) {
        frames.add(await codec.getNextFrame());
      }
      final cyclic = codec.repetitionCount == -1;
      codec.dispose();
      if (mounted && figure == widget.figure) {
        setState(() {
          _frames = frames;
          _cyclic = cyclic;
        });
        _schedule();
        return;
      }
    } catch (_) {
      // Sin animación: se queda la miniatura.
    }
    for (final f in frames) {
      f.image.dispose();
    }
  }

  void _schedule() {
    _timer?.cancel();
    if (!widget.animate || _frames.length < 2 || !_moving) return;
    final last = _frames.length - 1;
    final atEnd = !_cyclic && (_index == 0 || _index == last);
    _timer = Timer(
      _frames[_index].duration + (atEnd ? _hold : Duration.zero),
      () {
        setState(() {
          if (_cyclic) {
            _index = (_index + 1) % _frames.length;
          } else {
            if (_index == 0) _step = 1;
            if (_index == last) _step = -1;
            _index += _step;
          }
        });
        _schedule();
      },
    );
  }

  void _clear() {
    for (final f in _frames) {
      f.image.dispose();
    }
    _frames = const [];
    _loading = null;
    _index = 0;
    _step = 1;
  }

  @override
  void dispose() {
    _timer?.cancel();
    _clear();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.animate && _frames.isNotEmpty) {
      final still = MediaQuery.disableAnimationsOf(context) && !_cyclic;
      return RawImage(
        image: _frames[still ? _frames.length - 1 : _index].image,
        width: widget.size,
        height: widget.size,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.medium,
      );
    }
    return Image.asset(
      'assets/figures/${widget.figure}-thumb.webp',
      width: widget.size,
      height: widget.size,
      filterQuality: FilterQuality.medium,
      errorBuilder: (_, _, _) => widget.fallback,
    );
  }
}
