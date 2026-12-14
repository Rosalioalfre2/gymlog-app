import 'dart:io';

import 'package:gymlog/features/backup/drive_gateway.dart';

class FakeDriveGateway implements DriveGateway {
  FakeDriveGateway({List<DriveBackup>? backups, this.error})
    : backups = backups ?? [];
  final List<DriveBackup> backups;
  final Map<String, List<int>> blobs = {};
  Object? error;
  final uploaded = <String>[];

  @override
  Future<List<DriveBackup>> listBackups() async {
    if (error != null) throw error!;
    return backups;
  }

  @override
  Future<void> upload(File zip) async {
    if (error != null) throw error!;
    uploaded.add(zip.uri.pathSegments.last);
    blobs[zip.uri.pathSegments.last] = await zip.readAsBytes();
  }

  @override
  Future<File> download(DriveBackup backup, Directory into) async {
    if (error != null) throw error!;
    await into.create(recursive: true);
    final f = File('${into.path}/${backup.id}.zip');
    await f.writeAsBytes(blobs[backup.id] ?? const []);
    return f;
  }
}
