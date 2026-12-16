import 'package:flutter/material.dart';

import '../../l10n/l10n.dart';
import '../../theme.dart';
import '../catalog/catalog_data.dart' show exerciseNameFor, muscleGroupLabel;
import '../settings/profile_avatar.dart';
import '../../units.dart';
import 'share_data.dart';

/// Ancho lógico fijo de la tarjeta; la imagen final se escala a 1080 px.
const shareCardWidth = 360.0;
const shareImageWidth = 1080.0;

const _heat = [
  GymColors.tarjeta2,
  Color(0xFF2F3D0F),
  Color(0xFF6E8F1B),
  GymColors.acento,
];

class ShareCard extends StatelessWidget {
  const ShareCard({
    super.key,
    required this.data,
    required this.options,
    required this.format,
  });

  final ShareData data;
  final ShareOptions options;
  final ShareFormat format;

  bool get _hayRecords => options.records && data.records.isNotEmpty;
  bool get _hayMusculos => options.musculos && data.musculos.isNotEmpty;
  bool get _historia => format == ShareFormat.historia;
  bool get _grande => !options.calendario && !_hayRecords;

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final lang = langOf(context);
    final nombre = data.nombre.trim();
    final perfil = options.perfil;
    final gym = options.gimnasio ? data.gimnasio?.trim() : null;
    return Container(
      width: shareCardWidth,
      height: shareCardWidth / format.aspect,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: GymColors.tarjeta,
        borderRadius: BorderRadius.circular(28),
      ),
      child: DefaultTextStyle(
        style: const TextStyle(color: GymColors.texto, fontSize: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _header(nombre, perfil),
            if (options.racha) ...[const SizedBox(height: 12), _stats(l10n)],
            const SizedBox(height: 12),
            Expanded(
              child: _grande && _hayMusculos
                  ? _muscles(l10n, lang)
                  : _middle(l10n, lang),
            ),
            if (!_grande && _hayMusculos) ...[
              const SizedBox(height: 12),
              _muscles(l10n, lang),
            ],
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'GymLog',
                  style: TextStyle(
                    color: GymColors.acento,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (gym != null && gym.isNotEmpty)
                  Flexible(
                    child: Text(
                      gym,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: GymColors.textoTenue),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _header(String nombre, bool perfil) {
    final periodo = Text(
      data.etiquetaPeriodo,
      style: const TextStyle(
        color: GymColors.textoTenue,
        fontWeight: FontWeight.w600,
      ),
    );
    if (!perfil) return Align(alignment: Alignment.centerRight, child: periodo);
    final foto = data.fotoPath;
    return Row(
      children: [
        ProfileAvatar(name: nombre, photoPath: foto, size: 36),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            nombre,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
        ),
        periodo,
      ],
    );
  }

  Widget _stats(AppLocalizations l10n) {
    final size = _grande ? 36.0 : 26.0;
    final pad = _grande ? 14.0 : 8.0;
    Widget cell(String v, String l, {bool accent = false}) => Expanded(
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 10, vertical: pad),
        decoration: BoxDecoration(
          color: GymColors.tarjeta2,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                v,
                style: TextStyle(
                  fontSize: size,
                  fontWeight: FontWeight.w800,
                  height: 1.1,
                  color: accent ? GymColors.acento : GymColors.texto,
                ),
              ),
            ),
            Text(
              l,
              style: const TextStyle(fontSize: 12, color: GymColors.textoTenue),
            ),
          ],
        ),
      ),
    );
    return Row(
      children: [
        cell('${data.entrenos}', l10n.statWorkouts, accent: true),
        const SizedBox(width: 8),
        cell(l10n.dayCount(data.rachaDias), l10n.statStreakShort),
        const SizedBox(width: 8),
        cell('${data.seriesTotales}', l10n.statSets),
      ],
    );
  }

  Widget _middle(AppLocalizations l10n, String lang) {
    final cal = options.calendario;
    if (_historia) {
      return Column(
        children: [
          if (cal) Expanded(child: Center(child: _calendar(l10n))),
          if (_hayRecords) ...[
            if (cal) const SizedBox(height: 12),
            if (cal)
              _records(l10n, lang, columns: 1)
            else
              Expanded(child: _records(l10n, lang, columns: 1)),
          ],
        ],
      );
    }
    if (cal && _hayRecords) {
      return Row(
        children: [
          Expanded(child: _calendar(l10n)),
          const SizedBox(width: 16),
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: SizedBox(
                width: (shareCardWidth - 40 - 16) / 2,
                child: _records(l10n, lang, columns: 1),
              ),
            ),
          ),
        ],
      );
    }
    if (cal) return Center(child: _calendar(l10n));
    if (_hayRecords) return _records(l10n, lang, columns: 2);
    return const SizedBox.shrink();
  }

  Widget _calendar(AppLocalizations l10n) => LayoutBuilder(
    builder: (context, c) {
      final n = data.niveles.length;
      final cols = n > 35 ? (n / 7).ceil() : 7;
      final rows = (n / cols).ceil();
      const gap = 4.0;
      final cell = [
        (c.maxWidth - gap * (cols - 1)) / cols,
        (c.maxHeight - gap * (rows - 1)) / rows,
        cols == 7 ? (_historia ? 46.0 : 34.0) : (_historia ? 22.0 : 18.0),
      ].reduce((a, b) => a < b ? a : b).clamp(2.0, 60.0);
      return Semantics(
        label: l10n.toggleHeatCalendar,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var r = 0; r < rows; r++)
              Padding(
                padding: EdgeInsets.only(top: r == 0 ? 0 : gap),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var k = 0; k < cols; k++)
                      Padding(
                        padding: EdgeInsets.only(left: k == 0 ? 0 : gap),
                        child: r * cols + k < n
                            ? Container(
                                width: cell,
                                height: cell,
                                decoration: BoxDecoration(
                                  color:
                                      _heat[data.niveles[r * cols + k].clamp(
                                        0,
                                        3,
                                      )],
                                  borderRadius: BorderRadius.circular(
                                    cell * .25,
                                  ),
                                ),
                              )
                            : SizedBox(width: cell, height: cell),
                      ),
                  ],
                ),
              ),
          ],
        ),
      );
    },
  );

  Widget _records(AppLocalizations l10n, String lang, {required int columns}) {
    final list = data.records.take(3).toList();
    final titulo = Text(
      l10n.recordsTitle,
      style: const TextStyle(fontSize: 12, color: GymColors.textoTenue),
    );
    Widget nombre(ShareRecord r) => Text(
      exerciseNameFor(r.ejercicio, lang: lang),
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: const TextStyle(fontSize: 13),
    );
    Text peso(ShareRecord r, double size) => Text(
      formatWeight(r.pesoKg, data.unidad),
      style: TextStyle(
        fontSize: size,
        fontWeight: FontWeight.w800,
        color: GymColors.acento,
      ),
    );
    if (_historia) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          titulo,
          const SizedBox(height: 6),
          for (final r in list)
            Container(
              margin: const EdgeInsets.only(bottom: 6),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: GymColors.tarjeta2,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  Expanded(child: nombre(r)),
                  const SizedBox(width: 8),
                  peso(r, 20),
                ],
              ),
            ),
        ],
      );
    }
    final items = [
      for (final r in list)
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [nombre(r), peso(r, 20)],
        ),
    ];
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        titulo,
        const SizedBox(height: 6),
        if (columns == 1)
          for (final i in items)
            Padding(padding: const EdgeInsets.only(bottom: 6), child: i)
        else
          Wrap(
            spacing: 16,
            runSpacing: 8,
            children: [
              for (final i in items)
                SizedBox(width: (shareCardWidth - 40 - 16) / 2, child: i),
            ],
          ),
      ],
    );
  }

  Widget _muscles(AppLocalizations l10n, String lang) {
    final m = data.musculos.take(4).toList();
    if (_grande) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.mostWorkedMuscles,
            style: const TextStyle(fontSize: 13, color: GymColors.textoTenue),
          ),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                for (final x in m)
                  Row(
                    children: [
                      SizedBox(
                        width: 72,
                        child: Text(
                          muscleGroupLabel(x.grupo, lang: lang),
                          style: const TextStyle(fontSize: 14),
                        ),
                      ),
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(5),
                          child: LinearProgressIndicator(
                            value: x.porcentaje / 100,
                            minHeight: 10,
                            color: GymColors.acento,
                            backgroundColor: GymColors.tarjeta2,
                          ),
                        ),
                      ),
                      SizedBox(
                        width: 48,
                        child: Text(
                          '${x.porcentaje}%',
                          textAlign: TextAlign.end,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: GymColors.acento,
                          ),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ],
      );
    }
    return Column(
      children: [
        Row(
          children: [
            for (var i = 0; i < m.length; i++)
              Expanded(
                flex: m[i].porcentaje.clamp(1, 100),
                child: Container(
                  height: 8,
                  margin: EdgeInsets.only(left: i == 0 ? 0 : 2),
                  decoration: BoxDecoration(
                    color: _heat[(3 - i).clamp(0, 3)],
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            for (final x in m)
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    '${muscleGroupLabel(x.grupo, lang: lang)} ${x.porcentaje}%',
                    style: const TextStyle(
                      fontSize: 11,
                      color: GymColors.textoTenue,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
