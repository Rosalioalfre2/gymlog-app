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
  static Future<void>? _init;

  /// Pide sesión y permiso solo cuando hace falta, nunca al abrir la app.
  Future<drive.DriveApi> _api() async {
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

  Future<String?> _folderId(drive.DriveApi api) async {
    final r = await api.files.list(
      q: "mimeType = 'application/vnd.google-apps.folder' and name = '$_folderName' and trashed = false",
      spaces: 'drive',
      $fields: 'files(id)',
    );
    return r.files?.firstOrNull?.id;
  }

  @override
  Future<List<DriveBackup>> listBackups() async {
    final api = await _api();
    final folder = await _folderId(api);
    if (folder == null) return [];
    final r = await api.files.list(
      q: "'$folder' in parents and trashed = false and name contains 'gymlog-backup-'",
      orderBy: 'modifiedTime desc',
      pageSize: 50,
      $fields: 'files(id,name,modifiedTime,size)',
    );
    return [
      for (final f in r.files ?? <drive.File>[])
        DriveBackup(
          id: f.id!,
          name: f.name ?? '',
          modified: f.modifiedTime ?? DateTime.fromMillisecondsSinceEpoch(0),
          size: int.tryParse(f.size ?? '') ?? 0,
        ),
    ];
  }

  @override
  Future<void> upload(File zip) async {
    final api = await _api();
    var folder = await _folderId(api);
    folder ??= (await api.files.create(
      drive.File()
        ..name = _folderName
        ..mimeType = 'application/vnd.google-apps.folder',
    )).id;
    final name = zip.uri.pathSegments.last;
    await api.files.create(
      drive.File()
        ..name = name
        ..parents = [folder!],
      uploadMedia: drive.Media(zip.openRead(), await zip.length()),
    );
  }

  @override
  Future<File> download(DriveBackup backup, Directory into) async {
    final api = await _api();
    final media = await api.files.get(
      backup.id,
      downloadOptions: drive.DownloadOptions.fullMedia,
    ) as drive.Media;
    await into.create(recursive: true);
    final out = File('${into.path}/${backup.id}.zip');
    final sink = out.openWrite();
    await media.stream.pipe(sink);
    return out;
  }
}
