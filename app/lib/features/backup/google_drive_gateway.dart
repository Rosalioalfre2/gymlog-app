import 'dart:io';

import 'package:extension_google_sign_in_as_googleapis_auth/extension_google_sign_in_as_googleapis_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:googleapis/drive/v3.dart' as drive;

import 'drive_gateway.dart';

/// Solo archivos creados por la app.
const driveScope = 'https://www.googleapis.com/auth/drive.file';
const _folderName = 'GymLog';

/// Client ID "web" de Google Cloud (se pasa con --dart-define; ver README).
const _serverClientId = String.fromEnvironment('GOOGLE_SERVER_CLIENT_ID');

class GoogleDriveGateway implements DriveGateway {
  /// [api] solo se inyecta en pruebas.
  GoogleDriveGateway({drive.DriveApi? api, this.keep = 10}) : _injected = api;

  static Future<void>? _init;
  final drive.DriveApi? _injected;

  /// Cuántos respaldos se conservan en Drive tras subir uno nuevo.
  final int keep;
  Future<String>? _creatingFolder;

  /// Pide sesión y permiso solo cuando hace falta, nunca al abrir la app.
  Future<drive.DriveApi> _connect() async {
    if (_injected != null) return _injected;
    if (_serverClientId.isEmpty) throw const DriveNotConfigured();
    final signIn = GoogleSignIn.instance;
    _init ??= signIn.initialize(serverClientId: _serverClientId);
    await _init;
    try {
      final account = await signIn.authenticate(scopeHint: [driveScope]);
      final auth = await account.authorizationClient.authorizeScopes([
        driveScope,
      ]);
      return drive.DriveApi(auth.authClient(scopes: [driveScope]));
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled ||
          e.code == GoogleSignInExceptionCode.interrupted) {
        throw const DriveAuthCancelled();
      }
      if (e.code == GoogleSignInExceptionCode.clientConfigurationError ||
          e.code == GoogleSignInExceptionCode.providerConfigurationError) {
        throw const DriveNotConfigured();
      }
      rethrow;
    }
  }

  /// Si hay carpetas "GymLog" duplicadas (carrera entre dispositivos) se usa
  /// siempre la más antigua.
  Future<String?> _folderId(drive.DriveApi api) async {
    final r = await api.files.list(
      q: "mimeType = 'application/vnd.google-apps.folder' and name = '$_folderName' and trashed = false",
      spaces: 'drive',
      orderBy: 'createdTime',
      $fields: 'files(id,createdTime)',
    );
    return r.files?.firstOrNull?.id;
  }

  /// Un solo `create` en vuelo: llamadas simultáneas comparten la carpeta.
  Future<String> _ensureFolder(drive.DriveApi api) =>
      _creatingFolder ??= () async {
        try {
          final existing = await _folderId(api);
          if (existing != null) return existing;
          final f = await api.files.create(
            drive.File()
              ..name = _folderName
              ..mimeType = 'application/vnd.google-apps.folder',
          );
          return f.id!;
        } finally {
          _creatingFolder = null;
        }
      }();

  static final _backupName = RegExp(r'^gymlog-backup-.*\.zip$');

  Future<List<DriveBackup>> _list(drive.DriveApi api, String folder) async {
    final out = <DriveBackup>[];
    String? token;
    do {
      final r = await api.files.list(
        q: "'$folder' in parents and trashed = false and name contains 'gymlog-backup-'",
        orderBy: 'modifiedTime desc',
        pageSize: 100,
        pageToken: token,
        $fields: 'nextPageToken,files(id,name,modifiedTime,size)',
      );
      for (final f in r.files ?? <drive.File>[]) {
        if (!_backupName.hasMatch(f.name ?? '')) continue;
        out.add(
          DriveBackup(
            id: f.id!,
            name: f.name!,
            modified: f.modifiedTime ?? DateTime.fromMillisecondsSinceEpoch(0),
            size: int.tryParse(f.size ?? '') ?? 0,
          ),
        );
      }
      token = r.nextPageToken;
    } while (token != null);
    return out;
  }

  @override
  Future<List<DriveBackup>> listBackups() async {
    final api = await _connect();
    final folder = await _folderId(api);
    if (folder == null) return [];
    return _list(api, folder);
  }

  @override
  Future<void> upload(File zip) async {
    final api = await _connect();
    final folder = await _ensureFolder(api);
    await api.files.create(
      drive.File()
        ..name = zip.uri.pathSegments.last
        ..parents = [folder],
      uploadMedia: drive.Media(zip.openRead(), await zip.length()),
    );
    // Retención: solo gymlog-backup-*.zip dentro de la carpeta de la app.
    try {
      final all = await _list(api, folder);
      for (final old in all.skip(keep)) {
        await api.files.delete(old.id);
      }
    } catch (_) {
      // Limpiar es secundario: el respaldo ya se subió.
    }
  }

  @override
  Future<File> download(DriveBackup backup, Directory into) async {
    final api = await _connect();
    final media = await api.files.get(
      backup.id,
      downloadOptions: drive.DownloadOptions.fullMedia,
    ) as drive.Media;
    await into.create(recursive: true);
    final out = File('${into.path}/${backup.id}.zip');
    var ok = false;
    try {
      final sink = out.openWrite();
      try {
        await media.stream.pipe(sink);
      } finally {
        await sink.close().catchError((_) {});
      }
      ok = true;
      return out;
    } finally {
      if (!ok && await out.exists()) await out.delete();
    }
  }
}
