import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../theme.dart';
import '../../units.dart';
import 'measurements_logic.dart';

/// Valores de referencia (en cm) para escalar las anchuras del modelo corporal.
class BodyModelDefaults {
  static const chestCm = 100.0;
  static const waistCm = 84.0;
  static const hipCm = 96.0;
  static const armCm = 34.0;
  static const thighCm = 56.0;
}

/// Dibuja un modelo corporal frontal cuyas anchuras de pecho, cintura, cadera,
/// brazo y muslo salen de [snapshot]. Opcionalmente muestra guías y valores.
class BodyModelPainter extends CustomPainter {
  BodyModelPainter({
    required this.snapshot,
    required this.unit,
    this.showGuides = true,
    this.silhouetteColor = const Color(0xFF4F5D6B),
    this.accentColor = GymColors.acento,
    this.labels = const {
      MeasurementField.chest: 'Pecho',
      MeasurementField.waist: 'Cintura',
      MeasurementField.hip: 'Cadera',
      MeasurementField.thigh: 'Muslo',
      MeasurementField.arm: 'Brazo',
    },
  });

  final BodySnapshot snapshot;
  final MeasurementUnit unit;
  final bool showGuides;
  final Color silhouetteColor;
  final Color accentColor;
  final Map<MeasurementField, String> labels;

  double _ratio(double? valueCm, double refCm) {
    if (valueCm == null || valueCm <= 0) return 1.0;
    return (valueCm / refCm).clamp(0.7, 1.45);
  }

  @override
  void paint(Canvas canvas, Size size) {
    // Altura total útil del modelo dentro del lienzo.
    final topPad = size.height * 0.05;
    final bottomPad = size.height * 0.05;
    final modelH = math.max(100.0, size.height - topPad - bottomPad);
    final s = modelH / 280.0; // Escala relativa al diseño de 280 px de alto.
    final cx = size.width / 2;

    final chestScale = _ratio(snapshot.chestCm, BodyModelDefaults.chestCm);
    final waistScale = _ratio(snapshot.waistCm, BodyModelDefaults.waistCm);
    final hipScale = _ratio(snapshot.hipCm, BodyModelDefaults.hipCm);
    final armScale = _ratio(snapshot.armCm, BodyModelDefaults.armCm);
    final thighScale = _ratio(snapshot.thighCm, BodyModelDefaults.thighCm);

    // Dimensiones del cuerpo escaladas (inspiradas en los frames 19 y 20).
    final headW = 27.0 * s;
    final headH = 32.0 * s;
    final neckW = 11.2 * s;
    final neckH = 11.5 * s;

    final chestW = 50.0 * s * chestScale;
    final chestH = 36.0 * s;

    final waistW = 42.5 * s * waistScale;
    final waistH = 40.0 * s;

    final hipW = 49.0 * s * hipScale;
    final hipH = 34.0 * s;

    final armW = 8.0 * s * armScale;
    final armH = 51.0 * s;
    final forearmW = armW * 0.8;
    final forearmH = 43.0 * s;
    final armGap = 3.5 * s;

    final thighW = 16.0 * s * thighScale;
    final thighH = 72.0 * s;
    final calfW = thighW * 0.72;
    final calfH = 66.0 * s;
    final legGap = 4.0 * s;

    final headTop = topPad;
    final neckTop = headTop + headH - 2.0 * s;
    final chestTop = neckTop + neckH - 1.0 * s;
    final waistTop = chestTop + chestH - 6.0 * s;
    final hipTop = waistTop + waistH - 6.0 * s;
    final thighTop = hipTop + hipH - 5.0 * s;
    final calfTop = thighTop + thighH + 2.0 * s;
    final armTop = chestTop + 4.0 * s;
    final forearmTop = armTop + armH + 2.0 * s;

    final bodyPaint = Paint()
      ..color = silhouetteColor
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    void rrect(double left, double top, double w, double h, double radius) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(left, top, w, h),
          Radius.circular(radius),
        ),
        bodyPaint,
      );
    }

    // Cabeza y cuello.
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx, headTop + headH / 2),
        width: headW,
        height: headH,
      ),
      bodyPaint,
    );
    rrect(cx - neckW / 2, neckTop, neckW, neckH, neckW * 0.4);

    // Torso: pecho, cintura y cadera.
    rrect(cx - chestW / 2, chestTop, chestW, chestH, 10 * s);
    rrect(cx - waistW / 2, waistTop, waistW, waistH, 8 * s);
    rrect(cx - hipW / 2, hipTop, hipW, hipH, 10 * s);

    // Brazos (izquierdo y derecho).
    final leftArmRight = cx - chestW / 2 - armGap;
    final rightArmLeft = cx + chestW / 2 + armGap;
    rrect(leftArmRight - armW, armTop, armW, armH, armW * 0.5);
    rrect(
      leftArmRight - armW - 1.2 * s,
      forearmTop,
      forearmW,
      forearmH,
      forearmW * 0.5,
    );
    rrect(rightArmLeft, armTop, armW, armH, armW * 0.5);
    rrect(
      rightArmLeft + (armW - forearmW) + 1.2 * s,
      forearmTop,
      forearmW,
      forearmH,
      forearmW * 0.5,
    );

    // Piernas (muslos y pantorrillas).
    final leftThighLeft = cx - legGap / 2 - thighW;
    final rightThighLeft = cx + legGap / 2;
    rrect(leftThighLeft, thighTop, thighW, thighH, thighW * 0.42);
    rrect(rightThighLeft, thighTop, thighW, thighH, thighW * 0.42);
    rrect(
      leftThighLeft + (thighW - calfW) / 2,
      calfTop,
      calfW,
      calfH,
      calfW * 0.45,
    );
    rrect(
      rightThighLeft + (thighW - calfW) / 2,
      calfTop,
      calfW,
      calfH,
      calfW * 0.45,
    );

    if (!showGuides) return;

    // Guías y etiquetas (izquierda: Pecho, Cintura, Cadera, Muslo; derecha: Brazo).
    final guidePaint = Paint()
      ..color = GymColors.textoTenue.withValues(alpha: 0.45)
      ..strokeWidth = 1.2;
    final dotPaint = Paint()
      ..color = accentColor
      ..style = PaintingStyle.fill;

    void drawGuide({
      required MeasurementField field,
      required double y,
      required double bodyEdgeX,
      required bool leftSide,
    }) {
      final label = labels[field] ?? '';
      final valueText = formatLength(snapshot.valueFor(field), unit);
      final labelPad = 10.0;
      final dotX = leftSide ? bodyEdgeX - 4 * s : bodyEdgeX + 4 * s;
      final lineEndX = leftSide
          ? math.min(dotX - 12, size.width * 0.28)
          : math.max(dotX + 12, size.width * 0.72);

      canvas.drawLine(Offset(lineEndX, y), Offset(dotX, y), guidePaint);
      canvas.drawCircle(Offset(dotX, y), 3.2, dotPaint);

      final titlePainter = TextPainter(
        text: TextSpan(
          text: label,
          style: const TextStyle(
            color: GymColors.textoTenue,
            fontSize: 11,
            fontWeight: FontWeight.w500,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();

      final valuePainter = TextPainter(
        text: TextSpan(
          text: valueText,
          style: const TextStyle(
            color: GymColors.texto,
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();

      final textX = leftSide
          ? labelPad
          : math.min(
              size.width - math.max(titlePainter.width, valuePainter.width) - labelPad,
              lineEndX + 8,
            );
      titlePainter.paint(canvas, Offset(textX, y - 15));
      valuePainter.paint(canvas, Offset(textX, y - 1));
    }

    drawGuide(
      field: MeasurementField.chest,
      y: chestTop + chestH * 0.48,
      bodyEdgeX: cx - chestW / 2,
      leftSide: true,
    );
    drawGuide(
      field: MeasurementField.waist,
      y: waistTop + waistH * 0.55,
      bodyEdgeX: cx - waistW / 2,
      leftSide: true,
    );
    drawGuide(
      field: MeasurementField.hip,
      y: hipTop + hipH * 0.55,
      bodyEdgeX: cx - hipW / 2,
      leftSide: true,
    );
    drawGuide(
      field: MeasurementField.thigh,
      y: thighTop + thighH * 0.45,
      bodyEdgeX: leftThighLeft,
      leftSide: true,
    );
    drawGuide(
      field: MeasurementField.arm,
      y: armTop + armH * 0.55,
      bodyEdgeX: rightArmLeft + armW,
      leftSide: false,
    );
  }

  @override
  bool shouldRepaint(covariant BodyModelPainter old) =>
      old.snapshot.chestCm != snapshot.chestCm ||
      old.snapshot.waistCm != snapshot.waistCm ||
      old.snapshot.hipCm != snapshot.hipCm ||
      old.snapshot.armCm != snapshot.armCm ||
      old.snapshot.thighCm != snapshot.thighCm ||
      old.unit != unit ||
      old.showGuides != showGuides ||
      old.silhouetteColor != silhouetteColor ||
      old.accentColor != accentColor;
}

/// Modelo corporal interactivo: tocar una zona abre el registro enfocado en
/// ese campo.
class InteractiveBodyModel extends StatelessWidget {
  const InteractiveBodyModel({
    super.key,
    required this.snapshot,
    required this.unit,
    required this.labels,
    this.onTapField,
    this.height = 310,
  });

  final BodySnapshot snapshot;
  final MeasurementUnit unit;
  final Map<MeasurementField, String> labels;
  final ValueChanged<MeasurementField>? onTapField;
  final double height;

  MeasurementField _fieldForTap(Offset local, Size size) {
    final relY = local.dy / size.height;
    final relX = local.dx / size.width;
    if (relX > 0.62 && relY >= 0.18 && relY <= 0.58) {
      return MeasurementField.arm;
    }
    if (relY < 0.34) return MeasurementField.chest;
    if (relY < 0.48) return MeasurementField.waist;
    if (relY < 0.62) return MeasurementField.hip;
    return MeasurementField.thigh;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = Size(constraints.maxWidth, height);
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapUp: onTapField == null
              ? null
              : (d) => onTapField!(_fieldForTap(d.localPosition, size)),
          child: SizedBox(
            width: size.width,
            height: size.height,
            child: CustomPaint(
              painter: BodyModelPainter(
                snapshot: snapshot,
                unit: unit,
                labels: labels,
              ),
            ),
          ),
        );
      },
    );
  }
}
