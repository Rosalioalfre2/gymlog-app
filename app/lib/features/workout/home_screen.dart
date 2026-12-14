import 'dart:io';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../data/database.dart';
import '../../theme.dart';
import 'sets.dart';
import 'widgets.dart';
import 'workout_scope.dart';
import 'workout_store.dart';

class _HomeData {
  _HomeData(this.profile, this.gym, this.pending, this.recent, this.week);
  final Profile? profile;
  final Gym gym;
  final Workout? pending;
  final List<WorkoutSummary> recent;

  /// Series por día, lunes (0) a domingo (6), más días entrenados de la semana.
  final ({List<int> sets, int workouts}) week;
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  WorkoutStore? _store;
  Future<_HomeData>? _data;
  bool _wasVisible = true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final s = WorkoutScope.of(context).store;
    // La pestaña vive en un IndexedStack: al volver a mostrarse TickerMode
    // pasa de false a true; se recarga para ver cambios de perfil, etc.
    final visible = TickerMode.valuesOf(context).enabled;
    final reshown = visible && !_wasVisible && _store != null;
    _wasVisible = visible;
    if (s != _store) {
      _store?.changes.removeListener(_reload);
      _store = s..changes.addListener(_reload);
      _data = _load();
    } else if (reshown) {
      _data = _load();
    }
  }

  @override
  void dispose() {
    _store?.changes.removeListener(_reload);
    super.dispose();
  }

  void _reload() {
    final next = _load();
    setState(() {
      _data = next;
    });
  }

  Future<_HomeData> _load() async {
    final s = _store!;
    final now = DateTime.now();
    final monday = DateTime(now.year, now.month, now.day - (now.weekday - 1));
    final days = List.filled(7, 0);
    final weekWorkouts = await s.since(monday);
    for (final w in weekWorkouts) {
      final i = daysBetween(monday, w.date);
      if (i >= 0 && i < 7) days[i] += (await s.summary(w)).sets;
    }
    return _HomeData(
      await s.profile.get(),
      await s.activeGym(),
      await s.unfinished(),
      [for (final w in await s.lastFinished(2)) await s.summary(w)],
      (sets: days, workouts: days.where((n) => n > 0).length),
    );
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: FutureBuilder<_HomeData>(
      future: _data,
      builder: (context, snap) {
        final d = snap.data;
        if (d == null) return const SizedBox.shrink();
        return _body(context, d);
      },
    ),
  );

  Widget _body(BuildContext context, _HomeData d) {
    final name = d.profile?.name.trim() ?? '';
    final now = DateTime.now();
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                name.isEmpty ? 'Hola' : 'Hola, $name',
                style: titleStyle,
              ),
            ),
            _Avatar(name: name, photoPath: d.profile?.photoPath),
          ],
        ),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerLeft,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: GymColors.tarjeta,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.circle, size: 8, color: GymColors.acento),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    '${d.gym.name} · ${d.gym.unit.name}',
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: GymColors.texto),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),
        if (d.pending != null) ...[
          GymCard(
            border: Border.all(color: GymColors.acento),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Entrenamiento en curso · '
                    '${relativeDay(d.pending!.date, now)}',
                    style: const TextStyle(
                      color: GymColors.texto,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                LinkButton(
                  'Continuar',
                  onPressed: () => context.push('/entreno/${d.pending!.id}'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],
        Semantics(
          button: true,
          label: 'Registrar entrenamiento',
          excludeSemantics: true,
          child: Material(
            color: GymColors.acento,
            borderRadius: BorderRadius.circular(28),
            child: InkWell(
              borderRadius: BorderRadius.circular(28),
              onTap: () => context.push('/entreno/nuevo'),
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 24, vertical: 32),
                child: SizedBox(
                  width: double.infinity,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Registrar entrenamiento',
                        style: TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w700,
                          color: GymColors.sobreAcento,
                        ),
                      ),
                      SizedBox(height: 6),
                      Text(
                        'Elige día y horario para empezar',
                        style: TextStyle(
                          fontSize: 14,
                          color: GymColors.sobreAcento,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 28),
        const Text(
          'Últimos entrenamientos',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: GymColors.texto,
          ),
        ),
        const SizedBox(height: 12),
        if (d.recent.isEmpty)
          const GymCard(
            child: Text('Aún no hay entrenamientos', style: mutedStyle),
          ),
        for (final r in d.recent)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: GymCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${relativeDay(r.workout.date, now)} · '
                    '${slotLabels[r.workout.timeSlot]!.$1}',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: GymColors.texto,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    [
                      '${r.exercises} ${r.exercises == 1 ? 'ejercicio' : 'ejercicios'}',
                      '${r.sets} ${r.sets == 1 ? 'serie' : 'series'}',
                      if (r.muscles.isNotEmpty) r.muscles.join(', '),
                    ].join(' · '),
                    style: mutedStyle,
                  ),
                ],
              ),
            ),
          ),
        const SizedBox(height: 4),
        _WeekCard(week: d.week, today: now.weekday - 1),
      ],
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.name, this.photoPath});
  final String name;
  final String? photoPath;

  @override
  Widget build(BuildContext context) {
    final file = photoPath == null ? null : File(photoPath!);
    final hasPhoto = file != null && file.existsSync();
    return Semantics(
      label: 'Perfil',
      child: CircleAvatar(
        radius: 24,
        backgroundColor: GymColors.acento,
        foregroundImage: hasPhoto ? FileImage(file) : null,
        child: Text(
          name.isEmpty ? '?' : name[0].toUpperCase(),
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: GymColors.sobreAcento,
          ),
        ),
      ),
    );
  }
}

class _WeekCard extends StatelessWidget {
  const _WeekCard({required this.week, required this.today});
  final ({List<int> sets, int workouts}) week;
  final int today;

  /// Nivel por series del día: 0, 1–9, 10–19, 20+.
  static int level(int sets) => sets == 0
      ? 0
      : sets < 10
      ? 1
      : sets < 20
      ? 2
      : 3;

  @override
  Widget build(BuildContext context) {
    const shades = [
      GymColors.fondo,
      Color(0xFF3D4D12),
      Color(0xFF7A9A1C),
      GymColors.acento,
    ];
    return GymCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  week.workouts == 1
                      ? '1 entreno esta semana'
                      : '${week.workouts} entrenos esta semana',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: GymColors.texto,
                  ),
                ),
              ),
              LinkButton(
                'Ver reporte ›',
                onPressed: () => context.push('/reporte'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              for (var i = 0; i < 7; i++)
                Expanded(
                  child: Semantics(
                    label: '${'LMXJVSD'[i]}: ${week.sets[i]} series',
                    excludeSemantics: true,
                    child: Column(
                      children: [
                        Container(
                          height: 40,
                          margin: const EdgeInsets.symmetric(horizontal: 3),
                          decoration: BoxDecoration(
                            color: shades[level(week.sets[i])],
                            borderRadius: BorderRadius.circular(10),
                            border: i == today
                                ? Border.all(
                                    color: GymColors.acento,
                                    width: 1.5,
                                  )
                                : null,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'LMXJVSD'[i],
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: i == today
                                ? FontWeight.w700
                                : FontWeight.w400,
                            color: i == today
                                ? GymColors.acento
                                : GymColors.textoTenue,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
