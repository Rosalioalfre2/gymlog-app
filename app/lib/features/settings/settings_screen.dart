import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:go_router/go_router.dart';

import '../../data/database.dart';
import '../../data/repositories.dart';
import '../../l10n/l10n.dart';
import '../../theme.dart';
import '../../units.dart';
import 'app_scope.dart';
import 'backup_section.dart';
import 'export_csv.dart';
import 'profile_avatar.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  Profile? _profile;
  int _gyms = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _load();
  }

  Future<void> _load() async {
    final db = AppScope.of(context).db;
    final p = await ProfileRepository(db).get();
    final n = (await db.select(db.gyms).get()).length;
    if (mounted) {
      setState(() {
        _profile = p;
        _gyms = n;
      });
    }
  }

  // Tras volver de otra pantalla, refresca nombre/foto/conteo.
  Future<void> _go(String path) async {
    await context.push(path);
    if (mounted) _load();
  }

  Future<void> _exportCsv() async {
    final db = AppScope.of(context).db;
    final l10n = l10nOf(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await shareWorkoutCsv(db, await getTemporaryDirectory());
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.exportCsvError)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final prefs = AppScope.of(context).prefs;
    final name = _profile?.name ?? '';
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text(
            l10n.settingsTitle,
            style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 16),
          _Card(
            onTap: () => _go('/perfil'),
            label: l10n.editNameAndPhoto,
            child: Row(
              children: [
                ProfileAvatar(name: name, photoPath: _profile?.photoPath),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name.isEmpty ? l10n.yourProfile : name,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        l10n.editNameAndPhoto,
                        style: const TextStyle(color: GymColors.textoTenue),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, color: GymColors.textoTenue),
              ],
            ),
          ),
          const SizedBox(height: 20),
          _Label(l10n.languageLabel),
          ListenableBuilder(
            listenable: prefs,
            builder: (_, _) => Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: GymColors.tarjeta,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(
                children: [
                  for (final (code, text) in [
                    ('es', l10n.languageSpanish),
                    ('en', l10n.languageEnglish),
                  ])
                    Expanded(
                      child: _UnitOption(
                        text,
                        prefs.language == code,
                        () => prefs.setLanguage(code),
                      ),
                    ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
            child: Text(
              l10n.languageHint,
              style: const TextStyle(color: GymColors.textoTenue, fontSize: 13),
            ),
          ),
          const SizedBox(height: 20),
          _Label(l10n.preferredUnitLabel),
          ListenableBuilder(
            listenable: prefs,
            builder: (_, _) => Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: GymColors.tarjeta,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(
                children: [
                  for (final (u, text) in [
                    (WeightUnit.kg, l10n.unitKilograms),
                    (WeightUnit.lb, l10n.unitPounds),
                  ])
                    Expanded(
                      child: _UnitOption(
                        text,
                        prefs.preferredUnit == u,
                        () => prefs.setPreferredUnit(u),
                      ),
                    ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
            child: Text(
              l10n.preferredUnitHint,
              style: const TextStyle(color: GymColors.textoTenue, fontSize: 13),
            ),
          ),
          const SizedBox(height: 20),
          _Label(l10n.bodyMeasurementsUnitLabel),
          ListenableBuilder(
            listenable: prefs,
            builder: (_, _) => Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: GymColors.tarjeta,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(
                children: [
                  for (final (u, text) in [
                    (MeasurementUnit.cm, l10n.unitCentimeters),
                    (MeasurementUnit.inch, l10n.unitInches),
                  ])
                    Expanded(
                      child: _UnitOption(
                        text,
                        prefs.measurementUnit == u,
                        () => prefs.setMeasurementUnit(u),
                      ),
                    ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
            child: Text(
              l10n.bodyMeasurementsUnitHint,
              style: const TextStyle(color: GymColors.textoTenue, fontSize: 13),
            ),
          ),
          const SizedBox(height: 16),
          _Card(
            onTap: () => _go('/gimnasios'),
            label: l10n.myGyms,
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.myGyms,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Text(
                  '$_gyms',
                  style: const TextStyle(color: GymColors.textoTenue),
                ),
                const Icon(Icons.chevron_right, color: GymColors.textoTenue),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _Card(
            onTap: _exportCsv,
            label: l10n.exportCsvTitle,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.exportCsvTitle,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  l10n.exportCsvDescription,
                  style: const TextStyle(
                    color: GymColors.textoTenue,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const BackupSection(),
        ],
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(
      text,
      style: const TextStyle(
        color: GymColors.textoTenue,
        fontWeight: FontWeight.w600,
      ),
    ),
  );
}

class _Card extends StatelessWidget {
  const _Card({required this.child, required this.onTap, required this.label});
  final Widget child;
  final VoidCallback onTap;
  final String label;
  @override
  Widget build(BuildContext context) => Material(
    color: GymColors.tarjeta,
    borderRadius: BorderRadius.circular(20),
    child: InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: Semantics(
        button: true,
        label: label,
        excludeSemantics: true,
        child: Container(
          constraints: const BoxConstraints(minHeight: 64),
          padding: const EdgeInsets.all(16),
          child: child,
        ),
      ),
    ),
  );
}

class _UnitOption extends StatelessWidget {
  const _UnitOption(this.text, this.selected, this.onTap);
  final String text;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    label: text,
    excludeSemantics: true,
    child: InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
        height: 48,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? GymColors.acento : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Text(
          text,
          style: TextStyle(
            fontWeight: FontWeight.w700,
            color: selected ? GymColors.sobreAcento : GymColors.texto,
          ),
        ),
      ),
    ),
  );
}
