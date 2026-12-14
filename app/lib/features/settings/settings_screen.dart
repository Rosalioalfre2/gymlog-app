import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../data/database.dart';
import '../../data/repositories.dart';
import '../../theme.dart';
import '../../units.dart';
import 'app_scope.dart';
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

  @override
  Widget build(BuildContext context) {
    final prefs = AppScope.of(context).prefs;
    final name = _profile?.name ?? '';
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const Text(
            'Ajustes',
            style: TextStyle(fontSize: 32, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 16),
          _Card(
            onTap: () => _go('/perfil'),
            label: 'Editar nombre y foto',
            child: Row(
              children: [
                ProfileAvatar(name: name, photoPath: _profile?.photoPath),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name.isEmpty ? 'Tu perfil' : name,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const Text(
                        'Editar nombre y foto',
                        style: TextStyle(color: GymColors.textoTenue),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, color: GymColors.textoTenue),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const _Label('Unidad preferida'),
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
                    (WeightUnit.kg, 'Kilogramos (kg)'),
                    (WeightUnit.lb, 'Libras (lb)'),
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
          const SizedBox(height: 16),
          _Card(
            onTap: () => _go('/gimnasios'),
            label: 'Mis gimnasios',
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'Mis gimnasios',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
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
          const SizedBox(height: 20),
          const _Label('Respaldo en Google Drive'),
          // HUECO RESERVADO: otro worker entrega `BackupCard` en
          // features/backup/backup_card.dart. Reemplazar `BackupSlot()` por `BackupCard()`.
          const BackupSlot(),
        ],
      ),
    );
  }
}

/// Marcador de posición de la tarjeta de respaldo. Borrar al integrar `BackupCard`.
class BackupSlot extends StatelessWidget {
  const BackupSlot({super.key});

  @override
  Widget build(BuildContext context) => Container(
    key: const Key('backup_slot'),
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: GymColors.tarjeta,
      borderRadius: BorderRadius.circular(20),
    ),
    child: const Text(
      'Respaldo en Google Drive: próximamente.',
      style: TextStyle(color: GymColors.textoTenue),
    ),
  );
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
