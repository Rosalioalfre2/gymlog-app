import 'dart:io';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../data/database.dart';
import '../../l10n/l10n.dart';
import '../../theme.dart';
import '../catalog/cardio_activities.dart';
import '../settings/app_scope.dart';
import 'sets.dart';
import 'widgets.dart';
import 'workout_scope.dart';
import 'workout_store.dart';

class _RecentEntry {
  _RecentEntry.workout(this.workout)
    : activity = null,
      sortTime = workout!.workout.finishedAt ?? workout.workout.date;
  _RecentEntry.activity(this.activity)
    : workout = null,
      sortTime = activity!.createdAt;

  final WorkoutSummary? workout;
  final ActivityLog? activity;
  final DateTime sortTime;
}

class _HomeData {
  _HomeData(this.profile, this.gym, this.pending, this.recent, this.week);
  final Profile? profile;
  final Gym gym;
  final Workout? pending;
  final List<_RecentEntry> recent;

  /// Series por día, días con cardio y total de días entrenados de la semana.
  final ({List<int> sets, List<bool> cardio, int workouts}) week;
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
  String _lang = 'es';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final s = WorkoutScope.of(context).store;
    final lang = langOf(context);
    // La pestaña vive en un IndexedStack: al volver a mostrarse TickerMode
    // pasa de false a true; se recarga para ver cambios de perfil, etc.
    final visible = TickerMode.valuesOf(context).enabled;
    final reshown = visible && !_wasVisible && _store != null;
    final langChanged = lang != _lang && _store != null;
    _wasVisible = visible;
    _lang = lang;
    if (s != _store) {
      _store?.changes.removeListener(_reload);
      _store = s..changes.addListener(_reload);
      _data = _load();
    } else if (reshown || langChanged) {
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
    final cardioDays = List.filled(7, false);
    final weekWorkouts = await s.since(monday);
    for (final w in weekWorkouts) {
      final i = daysBetween(monday, w.date);
      if (i >= 0 && i < 7) days[i] += (await s.summary(w)).sets;
    }
    final weekActivities = await s.activities.since(monday);
    for (final a in weekActivities) {
      final i = daysBetween(monday, a.day);
      if (i >= 0 && i < 7) cardioDays[i] = true;
    }
    var trainedDays = 0;
    for (var i = 0; i < 7; i++) {
      if (days[i] > 0 || cardioDays[i]) trainedDays++;
    }
    final recentWorkouts = [
      for (final w in await s.lastFinished(3))
        _RecentEntry.workout(await s.summary(w, lang: _lang)),
    ];
    final recentActivities = [
      for (final a in await s.activities.recent(limit: 3))
        _RecentEntry.activity(a),
    ];
    final recent = [...recentWorkouts, ...recentActivities]
      ..sort((a, b) => b.sortTime.compareTo(a.sortTime));
    return _HomeData(
      await s.profile.get(),
      await s.activeGym(),
      await s.unfinished(),
      recent.take(3).toList(),
      (sets: days, cardio: cardioDays, workouts: trainedDays),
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
    final l10n = l10nOf(context);
    final lang = langOf(context);
    final name = d.profile?.name.trim() ?? '';
    final now = DateTime.now();
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                name.isEmpty ? l10n.hello : l10n.helloName(name),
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
                    l10n.workoutInProgress(
                      relativeDay(d.pending!.date, now, lang: lang),
                    ),
                    style: const TextStyle(
                      color: GymColors.texto,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                LinkButton(
                  l10n.continueAction,
                  onPressed: () => context.push('/entreno/${d.pending!.id}'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],
        Semantics(
          button: true,
          label: l10n.logWorkout,
          excludeSemantics: true,
          child: Material(
            color: GymColors.acento,
            borderRadius: BorderRadius.circular(28),
            child: InkWell(
              borderRadius: BorderRadius.circular(28),
              onTap: () => context.push('/entreno/nuevo'),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 32,
                ),
                child: SizedBox(
                  width: double.infinity,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.logWorkout,
                        style: const TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w700,
                          color: GymColors.sobreAcento,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        l10n.logWorkoutSubtitle,
                        style: const TextStyle(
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
        Text(
          l10n.recentWorkouts,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: GymColors.texto,
          ),
        ),
        const SizedBox(height: 12),
        if (d.recent.isEmpty)
          GymCard(child: Text(l10n.noWorkoutsYet, style: mutedStyle)),
        for (final entry in d.recent)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: entry.workout != null
                ? GymCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${relativeDay(entry.workout!.workout.date, now, lang: lang)} · '
                          '${slotLabelFor(entry.workout!.workout.timeSlot, lang: lang).$1}',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: GymColors.texto,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          [
                            l10n.exerciseCount(entry.workout!.exercises),
                            l10n.setCount(entry.workout!.sets),
                            if (entry.workout!.muscles.isNotEmpty)
                              entry.workout!.muscles.join(', '),
                          ].join(' · '),
                          style: mutedStyle,
                        ),
                      ],
                    ),
                  )
                : GymCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${relativeDay(entry.activity!.day, now, lang: lang)} · '
                          '${cardioActivityName(entry.activity!.activityId, lang: lang)}',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: GymColors.texto,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          formatActivitySummary(
                            entry.activity!,
                            unit:
                                AppScope.maybeOf(
                                  context,
                                )?.prefs.preferredUnit ??
                                d.gym.unit,
                            lang: lang,
                          ),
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
      label: l10nOf(context).profileSemantic,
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
  final ({List<int> sets, List<bool> cardio, int workouts}) week;
  final int today;

  /// Nivel por series del día: 0, 1–9, 10–19, 20+. Con cardio sin series = 1.
  static int level(int sets, {bool hasCardio = false}) => sets > 0
      ? (sets < 10
            ? 1
            : sets < 20
            ? 2
            : 3)
      : (hasCardio ? 1 : 0);

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final letters = weekdayLettersFor(langOf(context));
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
                  l10n.workoutsThisWeek(week.workouts),
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: GymColors.texto,
                  ),
                ),
              ),
              LinkButton(
                l10n.viewReportArrow,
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
                    label: l10n.daySetsSemantic(letters[i], week.sets[i]),
                    excludeSemantics: true,
                    child: Column(
                      children: [
                        Container(
                          height: 40,
                          margin: const EdgeInsets.symmetric(horizontal: 3),
                          decoration: BoxDecoration(
                            color: shades[level(
                              week.sets[i],
                              hasCardio: week.cardio[i],
                            )],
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
                          letters[i],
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
