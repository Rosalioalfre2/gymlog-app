import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../data/database.dart';
import '../../l10n/l10n.dart';
import '../../theme.dart';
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

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_gym == null) _loadGyms();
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

  Future<void> _start() async {
    final id = await WorkoutScope.of(context).store
        .start(_day, _slot, _gym!.id);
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
                      const Spacer(),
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
