import 'dart:io';

import 'package:flutter/material.dart';

import '../../theme.dart';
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
  bool get _grande => !options.calendario && !_hayRecords;

  @override
  Widget build(BuildContext context) {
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
            if (options.racha) ...[const SizedBox(height: 12), _stats()],
            const SizedBox(height: 12),
            Expanded(child: _middle()),
            if (options.musculos && data.musculos.isNotEmpty) ...[
              const SizedBox(height: 12),
              _muscles(),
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
    final inicial = nombre.isEmpty ? '' : nombre.characters.first.toUpperCase();
    return Row(
      children: [
        CircleAvatar(
          radius: 18,
          backgroundColor: GymColors.acento,
          foregroundColor: GymColors.sobreAcento,
          backgroundImage: foto == null ? null : FileImage(File(foto)),
          child: foto == null && inicial.isNotEmpty
              ? Text(
                  inicial,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                )
              : null,
        ),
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

  Widget _stats() {
    final size = _grande ? 36.0 : 26.0;
    Widget cell(String v, String l, {bool accent = false}) => Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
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
        cell('${data.entrenos}', 'Entrenos', accent: true),
        const SizedBox(width: 8),
        cell(data.rachaDias == 1 ? '1 día' : '${data.rachaDias} días', 'Racha'),
        const SizedBox(width: 8),
        cell('${data.seriesTotales}', 'Series'),
      ],
    );
  }

  Widget _middle() {
    final cal = options.calendario;
    if (cal && _hayRecords) {
      return Row(
        children: [
          Expanded(child: _calendar()),
          const SizedBox(width: 16),
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: SizedBox(
                width: (shareCardWidth - 40 - 16) / 2,
                child: _records(columns: 1),
              ),
            ),
          ),
        ],
      );
    }
    if (cal) return Center(child: _calendar());
    if (_hayRecords) return _records(columns: 2);
    return const SizedBox.shrink();
  }

  Widget _calendar() => LayoutBuilder(
    builder: (context, c) {
      final n = data.niveles.length;
      final cols = n > 35 ? (n / 7).ceil() : 7;
      final rows = (n / cols).ceil();
      const gap = 4.0;
      final cell = [
        (c.maxWidth - gap * (cols - 1)) / cols,
        (c.maxHeight - gap * (rows - 1)) / rows,
        cols == 7 ? 34.0 : 18.0,
      ].reduce((a, b) => a < b ? a : b).clamp(2.0, 60.0);
      return Semantics(
        label: 'Calendario de calor',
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

  Widget _records({required int columns}) {
    final items = [
      for (final r in data.records.take(3))
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              r.ejercicio,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 13),
            ),
            Text(
              formatWeight(r.pesoKg, data.unidad),
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: GymColors.acento,
              ),
            ),
          ],
        ),
    ];
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Récords',
          style: TextStyle(fontSize: 12, color: GymColors.textoTenue),
        ),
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

  Widget _muscles() {
    final m = data.musculos.take(4).toList();
    if (_grande) {
      return Column(
        children: [
          for (final x in m)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: [
                  SizedBox(
                    width: 70,
                    child: Text(x.grupo, style: const TextStyle(fontSize: 13)),
                  ),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: x.porcentaje / 100,
                        minHeight: 8,
                        color: GymColors.acento,
                        backgroundColor: GymColors.tarjeta2,
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 44,
                    child: Text(
                      '${x.porcentaje}%',
                      textAlign: TextAlign.end,
                      style: const TextStyle(fontSize: 13),
                    ),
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
                    '${x.grupo} ${x.porcentaje}%',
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
