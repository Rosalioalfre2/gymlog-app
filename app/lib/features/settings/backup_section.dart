import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';

import '../../app_root.dart';
import '../backup/backup_card.dart';
import '../backup/backup_service.dart';
import '../backup/google_drive_gateway.dart';
import 'app_scope.dart';

/// Conecta `BackupCard` con la base y las carpetas reales de la app.
class BackupSection extends StatefulWidget {
  const BackupSection({super.key});

  @override
  State<BackupSection> createState() => _BackupSectionState();
}

class _BackupSectionState extends State<BackupSection> {
  late final Future<(Directory, Directory)> _dirs = _load();

  Future<(Directory, Directory)> _load() async {
    final docs = await getApplicationDocumentsDirectory();
    final tmp = await getTemporaryDirectory();
    return (docs, tmp);
  }

  @override
  Widget build(BuildContext context) {
    final db = AppScope.of(context).db;
    return FutureBuilder(
      future: _dirs,
      builder: (context, snap) {
        if (!snap.hasData) return const SizedBox(height: 120);
        final (docs, tmp) = snap.data!;
        return BackupCard(
          service: BackupService(
            db: db,
            dbFile: File('${docs.path}/gymlog.sqlite'),
            photosDir: Directory('${docs.path}/photos'),
            workDir: tmp,
            reopenDatabase: AppRoot.reopen,
            suspendUi: AppRoot.suspend,
            prefs: AppScope.of(context).prefs.sharedPreferences,
          ),
          gateway: GoogleDriveGateway(),
        );
      },
    );
  }
}
