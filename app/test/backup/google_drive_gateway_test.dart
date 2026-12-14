import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:googleapis/drive/v3.dart' as drive;
import 'package:gymlog/features/backup/drive_gateway.dart';
import 'package:gymlog/features/backup/google_drive_gateway.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// Drive de mentira: responde a list/create/delete/get de la API real.
class _FakeDrive {
  final requests = <http.BaseRequest>[];
  final folders = <Map<String, String>>[]; // id, createdTime
  final files = <Map<String, Object?>>[]; // id, name, modifiedTime, size
  final deleted = <String>[];
  int folderCreates = 0;
  Stream<List<int>>? mediaBody;

  http.StreamedResponse _json(Object o) => http.StreamedResponse(
    Stream.value(utf8.encode(jsonEncode(o))),
    200,
    headers: {'content-type': 'application/json'},
  );

  late final client = MockClient.streaming((req, body) async {
    requests.add(req);
    final q = req.url.queryParameters['q'] ?? '';
    final path = req.url.path;
    if (req.method == 'GET' && req.url.queryParameters['alt'] == 'media') {
      return http.StreamedResponse(
        mediaBody!,
        200,
        headers: {'content-type': 'application/zip'},
      );
    }
    if (req.method == 'GET' && q.contains('google-apps.folder')) {
      return _json({'files': folders});
    }
    if (req.method == 'GET') {
      final token = req.url.queryParameters['pageToken'];
      final all = files;
      final start = token == null ? 0 : int.parse(token);
      final page = all.skip(start).take(5).toList();
      return _json({
        'files': page,
        if (start + 5 < all.length) 'nextPageToken': '${start + 5}',
      });
    }
    if (req.method == 'DELETE') {
      deleted.add(path.split('/').last);
      return http.StreamedResponse(Stream.value(const []), 204);
    }
    final text = utf8.decode(
      await body.expand((e) => e).toList(),
      allowMalformed: true,
    );
    if (text.contains('google-apps.folder')) {
      folderCreates++;
      await Future<void>.delayed(const Duration(milliseconds: 20));
      folders.add({
        'id': 'folder$folderCreates',
        'createdTime': '2026-01-01T00:00:00Z',
      });
      return _json({'id': 'folder$folderCreates'});
    }
    return _json({'id': 'nuevo'});
  });
}

void main() {
  late Directory tmp;
  late _FakeDrive fake;
  late GoogleDriveGateway gw;

  setUp(() {
    tmp = Directory.systemTemp.createTempSync('gymlog_gw_');
    fake = _FakeDrive();
    gw = GoogleDriveGateway(api: drive.DriveApi(fake.client), keep: 3);
  });
  tearDown(() => tmp.deleteSync(recursive: true));

  File zip() =>
      File('${tmp.path}/gymlog-backup-20261201-1000.zip')
        ..writeAsBytesSync([1, 2, 3]);

  test('carpetas duplicadas: usa la primera (más antigua) y pide orden por createdTime', () async {
    fake.folders.addAll([
      {'id': 'vieja', 'createdTime': '2026-01-01T00:00:00Z'},
      {'id': 'nueva', 'createdTime': '2026-02-01T00:00:00Z'},
    ]);
    await gw.listBackups();
    final list = fake.requests
        .where((r) => (r.url.queryParameters['q'] ?? '').contains('in parents'))
        .single;
    expect(list.url.queryParameters['q'], contains("'vieja' in parents"));
    final folderQ = fake.requests.first;
    expect(folderQ.url.queryParameters['orderBy'], 'createdTime');
  });

  test('subidas simultáneas crean una sola carpeta', () async {
    await Future.wait([gw.upload(zip()), gw.upload(zip())]);
    expect(fake.folderCreates, 1);
  });

  test('listado pagina con nextPageToken y solo devuelve gymlog-backup-*.zip', () async {
    fake.folders.add({'id': 'f', 'createdTime': '2026-01-01T00:00:00Z'});
    for (var i = 0; i < 12; i++) {
      fake.files.add({
        'id': 'id$i',
        'name': i == 3
            ? 'otro.txt'
            : 'gymlog-backup-2026${(12 - i).toString().padLeft(2, '0')}01-0000.zip',
        'modifiedTime': '2026-01-01T00:00:00Z',
        'size': '10',
      });
    }
    final list = await gw.listBackups();
    expect(list, hasLength(11));
    expect(list.any((b) => b.name == 'otro.txt'), isFalse);
  });

  test(
    'retención: conserva los últimos N y borra solo respaldos de la app',
    () async {
      fake.folders.add({'id': 'f', 'createdTime': '2026-01-01T00:00:00Z'});
      for (var i = 0; i < 6; i++) {
        fake.files.add({
          'id': 'b$i',
          'name': i == 1
              ? 'foto-personal.jpg'
              : 'gymlog-backup-2026010$i-0000.zip',
          'modifiedTime': '2026-01-01T00:00:00Z',
          'size': '10',
        });
      }
      await gw.upload(zip());
      // 5 respaldos válidos (b0,b2..b5), keep=3 → se borran los 2 últimos de la lista.
      expect(fake.deleted, ['b4', 'b5']);
      expect(fake.deleted, isNot(contains('b1')));
    },
  );

  test(
    'error a mitad de descarga borra el archivo parcial y relanza',
    () async {
      fake.mediaBody = Stream<List<int>>.multi((c) {
        c.add([1, 2, 3]);
        c.addError(const SocketException('corte'));
        c.close();
      });
      final b = DriveBackup(
        id: 'x1',
        name: 'gymlog-backup-1.zip',
        modified: DateTime(2026),
        size: 3,
      );
      await expectLater(gw.download(b, tmp), throwsA(anything));
      expect(File('${tmp.path}/x1.zip').existsSync(), isFalse);
    },
  );

  test('descarga completa deja el archivo', () async {
    fake.mediaBody = Stream.value([1, 2, 3]);
    final b = DriveBackup(
      id: 'x2',
      name: 'gymlog-backup-1.zip',
      modified: DateTime(2026),
      size: 3,
    );
    final f = await gw.download(b, tmp);
    expect(f.readAsBytesSync(), [1, 2, 3]);
  });
}
