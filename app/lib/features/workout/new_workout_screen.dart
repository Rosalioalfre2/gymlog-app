import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../data/database.dart';
import '../../l10n/l10n.dart';
import '../../theme.dart';
import 'routine_screen.dart';
import 'sets.dart';
import 'widgets.dart';
import 'workout_scope.dart';

class NewWorkoutScreen extends StatefulWidget {
  const NewWorkoutScreen({super.key});

  @override
  State<NewWorkoutScreen> createState() => _NewWorkoutScreenState();
}

class _NewWorkoutScreenState extends State<NewWorkoutScreen> {
  final _now = DateTime.now();
  late DateTime _day = dayOf(_now);
  late TimeSlot _slot = slotForHour(_now.hour);
  Gym? _gym;
  var _gyms = <Gym>[];
  bool _hasLast = false;
  Routine? _routine;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_gym == null) {
      _loadGyms();
      WorkoutScope.of(context).store.lastFinished(1).then((l) {
        if (mounted) setState(() => _hasLast = l.isNotEmpty);
      });
    }
  }

  Future<void> _loadGyms() async {
    final s = WorkoutScope.of(context).store;
    final g = await s.activeGym();
    final all = await s.gyms.all();
    if (mounted) {
      setState(() {
        _gym = g;
        _gyms = all;
      });
    }
  }

  Future<void> _pickDay() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _day,
      firstDate: DateTime(2020),
      lastDate: dayOf(_now),
    );
    if (d != null) setState(() => _day = d);
  }

  Future<void> _pickGym() async {
    final g = await showModalBottomSheet<Gym>(
      context: context,
      backgroundColor: GymColors.tarjeta,
      builder: (_) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            for (final g in _gyms)
              ListTile(
                minTileHeight: 56,
                title: Text('${g.name} · ${g.unit.name}'),
                trailing: g.id == _gym!.id
                    ? const Icon(Icons.check, color: GymColors.acento)
                    : null,
                onTap: () => Navigator.pop(context, g),
              ),
          ],
        ),
      ),
    );
    if (g != null) setState(() => _gym = g);
  }

  /// Elegir, editar o crear una rutina.
  Future<void> _pickRoutine() async {
    final l10n = l10nOf(context);
    final routines = await WorkoutScope.of(context).store.routines();
    if (!mounted) return;
    // (elegida, a editar): solo una de las dos, o ninguna para "nueva"
    final choice = await showModalBottomSheet<({Routine? pick, int? edit})>(
      context: context,
      backgroundColor: GymColors.tarjeta,
      builder: (c) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            ListTile(
              minTileHeight: 56,
              title: Text(l10n.noRoutine),
              trailing: _routine == null
                  ? const Icon(Icons.check, color: GymColors.acento)
                  : null,
              onTap: () => Navigator.pop(c, (pick: null, edit: 0)),
            ),
            for (final (i, r) in routines.indexed)
              ListTile(
                minTileHeight: 56,
                selected: r.routine.id == _routine?.id,
                selectedColor: GymColors.acento,
                title: Text(r.routine.name),
                subtitle: Text(l10n.exerciseCount(r.exercises.length)),
                trailing: IconButton(
                  icon: const Icon(Icons.edit_outlined),
                  tooltip: l10n.editRoutineTooltip(r.routine.name),
                  onPressed: () => Navigator.pop(c, (pick: null, edit: i + 1)),
                ),
                onTap: () => Navigator.pop(c, (pick: r.routine, edit: null)),
              ),
            ListTile(
              minTileHeight: 56,
              leading: const Icon(Icons.add, color: GymColors.acento),
              title: Text(l10n.newRoutine),
              onTap: () => Navigator.pop(c, (pick: null, edit: null)),
            ),
          ],
        ),
      ),
    );
    if (choice == null || !mounted) return;
    if (choice.pick != null || choice.edit == 0) {
      setState(() => _routine = choice.pick);
      return;
    }
    final old = choice.edit == null ? null : routines[choice.edit! - 1];
    final saved = await Navigator.of(context, rootNavigator: true).push<int>(
      MaterialPageRoute(
        builder: (_) => RoutineScreen(
          id: old?.routine.id,
          name: old?.routine.name ?? '',
          exercises: old?.exercises ?? const [],
        ),
      ),
    );
    if (!mounted) return;
    // Releer: el nombre pudo cambiar o la rutina haberse eliminado.
    final id = saved ?? _routine?.id;
    final now = await WorkoutScope.of(context).store.routines();
    if (mounted) {
      setState(
        () => _routine = now
            .where((r) => r.routine.id == id)
            .firstOrNull
            ?.routine,
      );
    }
  }

  Future<void> _start({bool repeatLast = false}) async {
    final store = WorkoutScope.of(context).store;
    // El último terminado se busca antes de crear el nuevo entreno.
    final last = repeatLast ? (await store.lastFinished(1)).firstOrNull : null;
    final id = await store.start(_day, _slot, _gym!.id);
    if (last != null) {
      await store.copyInto(id, last.id);
    } else if (_routine != null) {
      await store.addRoutine(id, _routine!.id);
    }
    if (mounted) context.pushReplacement('/entreno/$id');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final lang = langOf(context);
    return Scaffold(
      appBar: AppBar(
        backgroundColor: GymColors.fondo,
        leading: const BackButton(),
        elevation: 0,
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, box) => SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: box.maxHeight),
              child: IntrinsicHeight(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(l10n.newWorkoutTitle, style: titleStyle),
                      const SizedBox(height: 20),
                      Text(l10n.dayLabel, style: mutedStyle),
                      const SizedBox(height: 8),
                      _row(
                        longDay(_day, _now, lang: lang),
                        l10n.changeDaySemantic,
                        _pickDay,
                      ),
                      const SizedBox(height: 20),
                      Text(l10n.timeSlotLabel, style: mutedStyle),
                      const SizedBox(height: 8),
                      for (final pair in [
                        TimeSlot.values.sublist(0, 2),
                        TimeSlot.values.sublist(2),
                      ])
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: SizedBox(
                            height: 104,
                            child: Row(
                              children: [
                                Expanded(child: _slotTile(pair[0], lang)),
                                const SizedBox(width: 12),
                                Expanded(child: _slotTile(pair[1], lang)),
                              ],
                            ),
                          ),
                        ),
                      const SizedBox(height: 20),
                      Text(l10n.gymLabel, style: mutedStyle),
                      const SizedBox(height: 8),
                      _row(
                        _gym == null
                            ? ''
                            : '${_gym!.name} · ${_gym!.unit.name}',
                        l10n.changeGymSemantic,
                        _pickGym,
                      ),
                      const SizedBox(height: 20),
                      Text(l10n.routineLabel, style: mutedStyle),
                      const SizedBox(height: 8),
                      _row(
                        _routine?.name ?? l10n.noRoutine,
                        l10n.changeRoutineSemantic,
                        _pickRoutine,
                      ),
                      const SizedBox(height: 20),
                      const Spacer(),
                      if (_hasLast) ...[
                        OutlineAccentButton(
                          l10n.repeatLastWorkout,
                          onPressed: _gym == null
                              ? null
                              : () => _start(repeatLast: true),
                        ),
                        const SizedBox(height: 12),
                      ],
                      PrimaryButton(
                        l10n.startAction,
                        onPressed: _gym == null ? null : _start,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _row(String text, String semantics, VoidCallback onTap) => GymCard(
    padding: const EdgeInsets.fromLTRB(20, 4, 8, 4),
    child: Row(
      children: [
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: GymColors.texto,
            ),
          ),
        ),
        Semantics(
          label: semantics,
          child: LinkButton(l10nOf(context).change, onPressed: onTap),
        ),
      ],
    ),
  );

  Widget _slotTile(TimeSlot s, String lang) {
    final sel = s == _slot;
    final (name, range) = slotLabelFor(s, lang: lang);
    return Semantics(
      button: true,
      selected: sel,
      label: '$name, $range',
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => setState(() => _slot = s),
        child: Ink(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: sel ? const Color(0xFF222B0C) : GymColors.tarjeta,
            border: sel ? Border.all(color: GymColors.acento, width: 2) : null,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: sel ? GymColors.acento : GymColors.texto,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                range,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: mutedStyle,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
