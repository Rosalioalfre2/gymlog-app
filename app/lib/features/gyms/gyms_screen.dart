import 'package:flutter/material.dart';

import '../../data/repositories.dart';
import '../../theme.dart';
import '../../units.dart';
import '../settings/app_scope.dart';
import 'gym_actions.dart';

class GymsScreen extends StatefulWidget {
  const GymsScreen({super.key});

  @override
  State<GymsScreen> createState() => _GymsScreenState();
}

class _GymsScreenState extends State<GymsScreen> {
  List<GymEntry>? _entries;
  int? _active;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_entries == null) _load();
  }

  Future<void> _load() async {
    final scope = AppScope.of(context);
    final entries = await gymEntries(scope.db);
    final active = resolveActiveGym([
      for (final e in entries) e.gym,
    ], scope.prefs.activeGymId);
    if (active != null && active != scope.prefs.activeGymId) {
      await scope.prefs.setActiveGymId(active);
    }
    if (mounted) {
      setState(() {
        _entries = entries;
        _active = active;
      });
    }
  }

  Future<void> _setActive(int id) async {
    await AppScope.of(context).prefs.setActiveGymId(id);
    setState(() => _active = id);
  }

  Future<void> _edit([GymEntry? entry]) async {
    final result = await showDialog<({String name, WeightUnit unit})>(
      context: context,
      builder: (_) => _GymDialog(initial: entry),
    );
    if (result == null || !mounted) return;
    final db = AppScope.of(context).db;
    if (entry == null) {
      await GymRepository(db).add(result.name, result.unit);
    } else {
      await updateGym(db, entry.gym.id, result.name, result.unit);
    }
    await _load();
  }

  Future<void> _delete(GymEntry entry) async {
    final all = _entries!;
    if (all.length <= 1) {
      _snack('No puedes borrar tu único gimnasio.');
      return;
    }
    final target = all.firstWhere(
      (e) => e.gym.id == (_active == entry.gym.id ? null : _active),
      orElse: () => all.firstWhere((e) => e.gym.id != entry.gym.id),
    );
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('¿Borrar "${entry.gym.name}"?'),
        content: Text(
          entry.workouts > 0
              ? 'Tiene ${entry.workouts} entrenamiento(s). Pasarán a "${target.gym.name}". '
                    'Tus registros se conservan y se muestran convertidos a la unidad que uses.'
              : 'Esta acción no se puede deshacer.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Borrar'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final scope = AppScope.of(context);
    await deleteGym(scope.db, entry.gym.id, moveTo: target.gym.id);
    if (_active == entry.gym.id) {
      await scope.prefs.setActiveGymId(target.gym.id);
    }
    await _load();
  }

  void _snack(String m) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  @override
  Widget build(BuildContext context) {
    final entries = _entries;
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Gimnasios',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: entries == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(24),
              children: [
                const Text(
                  'Cada gimnasio guarda su unidad. Si cambias de unidad, tus registros se convierten solos.',
                  style: TextStyle(color: GymColors.textoTenue),
                ),
                const SizedBox(height: 16),
                if (entries.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 24),
                    child: Text(
                      'Aún no tienes gimnasios. Crea el primero.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: GymColors.textoTenue),
                    ),
                  ),
                for (final e in entries)
                  _GymTile(
                    entry: e,
                    active: e.gym.id == _active,
                    onUse: () => _setActive(e.gym.id),
                    onEdit: () => _edit(e),
                    onDelete: () => _delete(e),
                  ),
                const SizedBox(height: 16),
                SizedBox(
                  height: 56,
                  child: OutlinedButton(
                    onPressed: _edit,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: GymColors.acento,
                      side: const BorderSide(
                        color: GymColors.acento,
                        width: 1.5,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                    ),
                    child: const Text(
                      '+ Nuevo gimnasio',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

class _GymTile extends StatelessWidget {
  const _GymTile({
    required this.entry,
    required this.active,
    required this.onUse,
    required this.onEdit,
    required this.onDelete,
  });
  final GymEntry entry;
  final bool active;
  final VoidCallback onUse, onEdit, onDelete;

  @override
  Widget build(BuildContext context) {
    final g = entry.gym;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: active ? const Color(0xFF232B0E) : GymColors.tarjeta,
        borderRadius: BorderRadius.circular(18),
        border: active ? Border.all(color: GymColors.acento, width: 1.5) : null,
      ),
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: active ? null : onUse,
              child: Semantics(
                button: !active,
                label: active ? '${g.name}, gimnasio activo' : 'Usar ${g.name}',
                excludeSemantics: true,
                child: Container(
                  constraints: const BoxConstraints(minHeight: 80),
                  padding: const EdgeInsets.fromLTRB(20, 12, 8, 12),
                  alignment: Alignment.centerLeft,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        g.name,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        active ? 'Activo' : 'Usar este',
                        style: TextStyle(
                          color: active
                              ? GymColors.acento
                              : GymColors.textoTenue,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: active ? GymColors.acento : GymColors.tarjeta2,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              g.unit.name,
              style: TextStyle(
                fontWeight: FontWeight.w800,
                color: active ? GymColors.sobreAcento : GymColors.texto,
              ),
            ),
          ),
          PopupMenuButton<String>(
            tooltip: 'Opciones de ${g.name}',
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            onSelected: (v) => v == 'edit' ? onEdit() : onDelete(),
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'edit', child: Text('Editar')),
              PopupMenuItem(value: 'delete', child: Text('Borrar')),
            ],
          ),
        ],
      ),
    );
  }
}

class _GymDialog extends StatefulWidget {
  const _GymDialog({this.initial});
  final GymEntry? initial;

  @override
  State<_GymDialog> createState() => _GymDialogState();
}

class _GymDialogState extends State<_GymDialog> {
  late final _name = TextEditingController(
    text: widget.initial?.gym.name ?? '',
  );
  late WeightUnit _unit = widget.initial?.gym.unit ?? WeightUnit.kg;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final valid = _name.text.trim().isNotEmpty;
    return AlertDialog(
      title: Text(
        widget.initial == null ? 'Nuevo gimnasio' : 'Editar gimnasio',
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _name,
            autofocus: true,
            maxLength: 40,
            decoration: const InputDecoration(labelText: 'Nombre'),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 8),
          SegmentedButton<WeightUnit>(
            segments: const [
              ButtonSegment(value: WeightUnit.kg, label: Text('kg')),
              ButtonSegment(value: WeightUnit.lb, label: Text('lb')),
            ],
            selected: {_unit},
            onSelectionChanged: (s) => setState(() => _unit = s.first),
          ),
          if (widget.initial != null && widget.initial!.gym.unit != _unit)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text(
                'Tus registros se conservan y se muestran convertidos a la unidad que uses.',
                style: TextStyle(color: GymColors.textoTenue, fontSize: 12),
              ),
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        TextButton(
          onPressed: valid
              ? () => Navigator.pop(context, (
                  name: _name.text.trim(),
                  unit: _unit,
                ))
              : null,
          child: const Text('Guardar'),
        ),
      ],
    );
  }
}
