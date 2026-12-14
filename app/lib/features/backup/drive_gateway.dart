import 'dart:io';

/// Respaldo listado en Drive.
class DriveBackup {
  const DriveBackup({
    required this.id,
    required this.name,
    required this.modified,
    required this.size,
  });
  final String id;
  final String name;
  final DateTime modified;
  final int size;
}

/// Falta configurar OAuth (client ID de Google Cloud).
class DriveNotConfigured implements Exception {
  const DriveNotConfigured();
}

/// El usuario canceló el inicio de sesión o no concedió el permiso.
class DriveAuthCancelled implements Exception {
  const DriveAuthCancelled();
}

/// Acceso a la carpeta "GymLog" de Drive. El inicio de sesión ocurre en la
/// primera llamada, es decir, solo al pulsar Respaldar/Restaurar.
abstract class DriveGateway {
  /// Más recientes primero.
  Future<List<DriveBackup>> listBackups();
  Future<void> upload(File zip);
  Future<File> download(DriveBackup backup, Directory into);
}
