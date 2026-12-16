import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:go_router/go_router.dart';

import '../../l10n/l10n.dart';
import '../../theme.dart';
import 'share_card.dart';
import 'share_data.dart';
import 'share_image.dart';

/// Ruta '/compartir'. El coordinador la agrega al router con el adaptador real.
GoRoute shareRoute(ShareDataSource source) => GoRoute(
  path: '/compartir',
  builder: (_, _) => ShareScreen(source: source),
);

class ShareScreen extends StatefulWidget {
  const ShareScreen({super.key, required this.source});
  final ShareDataSource source;

  @override
  State<ShareScreen> createState() => _ShareScreenState();
}

class _ShareScreenState extends State<ShareScreen> {
  final _boundary = GlobalKey();
  ShareOptions _o = const ShareOptions();
  ShareData? _data;
  bool _error = false;
  bool _busy = false;
  int _req = 0;

  @override
  void initState() {
    super.initState();
    ShareOptions.restore().then((o) {
      if (!mounted) return;
      setState(() => _o = o);
      _load();
    });
  }

  Future<void> _load() async {
    final req = ++_req;
    setState(() {
      _data = null;
      _error = false;
    });
    try {
      final d = await widget.source.load(_o.period);
      if (mounted && req == _req) setState(() => _data = d);
    } catch (_) {
      // Sin detalles: no se registran datos del usuario.
      if (mounted && req == _req) setState(() => _error = true);
    }
  }

  void _set(ShareOptions o, {bool reload = false}) {
    setState(() => _o = o);
    o.save();
    if (reload) _load();
  }

  Future<void> _run(Future<String?> Function() action) async {
    final l10n = l10nOf(context);
    setState(() => _busy = true);
    String? msg;
    try {
      msg = await action();
    } catch (_) {
      msg = l10n.actionFailed;
    }
    if (!mounted) return;
    setState(() => _busy = false);
    if (msg != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    }
  }

  Future<Uint8List> _png() => renderPng(
    _boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary,
  );

  String _periodLabel(SharePeriod p, AppLocalizations l10n) => switch (p) {
    SharePeriod.semana => l10n.periodThisWeek,
    SharePeriod.mes => l10n.periodThisMonth,
    SharePeriod.noventaDias => l10n.periodLast90Days,
  };

  String _formatLabel(ShareFormat f, AppLocalizations l10n) => switch (f) {
    ShareFormat.cuadrada => l10n.formatSquare,
    ShareFormat.historia => l10n.formatStory,
  };

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final d = _data;
    final vacio = d != null && d.vacio;
    final listo = d != null && !vacio && !_busy;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: GymColors.fondo,
        title: Text(
          l10n.shareProgress,
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text(
            l10n.shareLocalNotice,
            style: const TextStyle(color: GymColors.textoTenue),
          ),
          const SizedBox(height: 16),
          _periodos(l10n),
          const SizedBox(height: 20),
          if (_error)
            Padding(
              padding: const EdgeInsets.all(32),
              child: Center(child: Text(l10n.shareLoadError)),
            )
          else if (d == null)
            const Padding(
              padding: EdgeInsets.all(48),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (vacio)
            _vacio(l10n)
          else ...[
            _formato(l10n),
            const SizedBox(height: 20),
            _preview(d),
            const SizedBox(height: 24),
            Text(
              l10n.shareWhatToInclude,
              style: const TextStyle(color: GymColors.textoTenue),
            ),
            const SizedBox(height: 8),
            _toggles(l10n),
            const SizedBox(height: 12),
            Text(
              l10n.sharePrivacyNotice,
              style: const TextStyle(color: GymColors.textoTenue),
            ),
          ],
          const SizedBox(height: 16),
          if (vacio)
            _boton(
              l10n.logWorkout,
              true,
              () => context.push('/entreno/nuevo'),
              icon: Icons.add,
            ),
          if (d != null) ...[
            if (!vacio)
              _boton(
                l10n.shareAction,
                listo,
                () => _run(() async {
                  await sharePng(await _png());
                  return null;
                }),
                icon: Icons.ios_share,
              ),
            const SizedBox(height: 12),
            _boton(
              l10n.saveImage,
              listo,
              () => _run(
                () async => await savePng(await _png())
                    ? l10n.imageSaved
                    : l10n.imageSaveNoPermission,
              ),
              icon: Icons.download,
              outlined: true,
            ),
          ],
        ],
      ),
    );
  }

  Widget _periodos(AppLocalizations l10n) => Container(
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(
      color: GymColors.tarjeta,
      borderRadius: BorderRadius.circular(16),
    ),
    child: IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final p in SharePeriod.values)
            Expanded(
              child: _Chip(
                _periodLabel(p, l10n),
                _o.period == p,
                () => _set(_o.copyWith(period: p), reload: true),
              ),
            ),
        ],
      ),
    ),
  );

  Widget _formato(AppLocalizations l10n) => Wrap(
    crossAxisAlignment: WrapCrossAlignment.center,
    spacing: 8,
    children: [
      Padding(
        padding: const EdgeInsets.only(right: 4),
        child: Text(
          l10n.formatLabel,
          style: const TextStyle(color: GymColors.textoTenue),
        ),
      ),
      for (final f in ShareFormat.values)
        _Chip(
          _formatLabel(f, l10n),
          _o.format == f,
          () => _set(_o.copyWith(format: f)),
        ),
    ],
  );

  Widget _preview(ShareData d) {
    final maxH = (MediaQuery.sizeOf(context).height * 0.6).clamp(200.0, 520.0);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: GymColors.fondo,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: GymColors.tarjeta2),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxH),
          child: FittedBox(
            child: RepaintBoundary(
              key: _boundary,
              child: ShareCard(data: d, options: _o, format: _o.format),
            ),
          ),
        ),
      ),
    );
  }

  Widget _toggles(AppLocalizations l10n) {
    Widget t(String l, bool v, ShareOptions Function(bool) f) => SwitchListTile(
      title: Text(l, style: const TextStyle(fontWeight: FontWeight.w600)),
      value: v,
      onChanged: (b) => _set(f(b)),
      thumbColor: WidgetStateProperty.resolveWith(
        (st) => st.contains(WidgetState.selected)
            ? GymColors.sobreAcento
            : GymColors.textoTenue,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (st) => st.contains(WidgetState.selected)
            ? GymColors.acento
            : const Color(0xFF3A444F),
      ),
      trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
    );
    return Material(
      color: GymColors.tarjeta,
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          t(
            l10n.toggleHeatCalendar,
            _o.calendario,
            (b) => _o.copyWith(calendario: b),
          ),
          t(
            l10n.toggleStreakAndWorkouts,
            _o.racha,
            (b) => _o.copyWith(racha: b),
          ),
          t(
            l10n.toggleMaxWeight,
            _o.records,
            (b) => _o.copyWith(records: b),
          ),
          t(
            l10n.toggleMostWorkedMuscles,
            _o.musculos,
            (b) => _o.copyWith(musculos: b),
          ),
          t(l10n.toggleProfile, _o.perfil, (b) => _o.copyWith(perfil: b)),
          t(l10n.toggleGymName, _o.gimnasio, (b) => _o.copyWith(gimnasio: b)),
        ],
      ),
    );
  }

  Widget _vacio(AppLocalizations l10n) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 48),
    child: Column(
      children: [
        const Icon(Icons.grid_view_rounded, size: 72, color: GymColors.tarjeta2),
        const SizedBox(height: 24),
        Text(
          l10n.shareEmptyTitle,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        Text(
          l10n.shareEmptyBody,
          textAlign: TextAlign.center,
          style: const TextStyle(color: GymColors.textoTenue),
        ),
      ],
    ),
  );

  Widget _boton(
    String label,
    bool enabled,
    VoidCallback onTap, {
    IconData? icon,
    bool outlined = false,
  }) {
    final style =
        (outlined ? OutlinedButton.styleFrom : FilledButton.styleFrom)(
          minimumSize: const Size.fromHeight(56),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        );
    final child = FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[Icon(icon), const SizedBox(width: 8)],
          Text(label),
        ],
      ),
    );
    final cb = enabled ? onTap : null;
    return outlined
        ? OutlinedButton(onPressed: cb, style: style, child: child)
        : FilledButton(onPressed: cb, style: style, child: child);
  }
}

/// Pastilla visual de 36 px con área táctil de 48.
class _Chip extends StatelessWidget {
  const _Chip(this.label, this.selected, this.onTap);
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    label: label,
    excludeSemantics: true,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Container(
            constraints: const BoxConstraints(minHeight: 36),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: selected ? GymColors.acento : Colors.transparent,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Center(
              widthFactor: 1,
              child: Text(
                label,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                  color: selected ? GymColors.sobreAcento : GymColors.texto,
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
