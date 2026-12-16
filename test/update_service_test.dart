import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:my_library/data/update/release_info.dart';
import 'package:my_library/data/update/update_service.dart';

final _json = jsonEncode({
  'tag_name': 'v1.0.0+2',
  'body': 'Notes',
  'assets': [
    {'name': 'app.apk', 'browser_download_url': 'https://x/app.apk'},
  ],
});

final _release = ReleaseInfo(
  versionName: '1.0.0',
  build: 2,
  notes: '',
  apkUrl: Uri.parse('https://x/app.apk'),
  size: 4,
);

void main() {
  late Directory dir;

  setUp(() => dir = Directory.systemTemp.createTempSync('update_test'));
  tearDown(() => dir.deleteSync(recursive: true));

  UpdateService service(http.Client client) =>
      UpdateService(client: client, repo: 'a/b', cacheDir: dir);

  test('fetchLatest returns the release on 200', () async {
    final s = service(MockClient((_) async => http.Response(_json, 200)));
    final r = await s.fetchLatest();
    expect(r!.build, 2);
  });

  test('fetchLatest reads version.json from the latest release download', () async {
    Uri? asked;
    final s = service(MockClient((req) async {
      asked = req.url;
      return http.Response(_json, 200);
    }));
    await s.fetchLatest();
    expect(asked.toString(),
        'https://github.com/a/b/releases/latest/download/version.json');
  });

  test('notes in other alphabets are read as UTF-8', () async {
    final body = utf8.encode(jsonEncode({
      'tag_name': 'v1.0.0+2',
      'body': 'Новые полки, oʻzbekcha',
      'assets': [
        {'name': 'app.apk', 'browser_download_url': 'https://x/app.apk'},
      ],
    }));
    // No charset, as GitHub sends for a downloaded file.
    final s = service(MockClient((_) async => http.Response.bytes(body, 200,
        headers: {'content-type': 'application/octet-stream'})));
    expect((await s.fetchLatest())!.notes, 'Новые полки, oʻzbekcha');
  });

  test('fetchLatest returns null on HTTP 403', () async {
    final s = service(MockClient((_) async => http.Response('', 403)));
    expect(await s.fetchLatest(), isNull);
  });

  test('fetchLatest returns null on invalid JSON', () async {
    final s = service(MockClient((_) async => http.Response('<html>', 200)));
    expect(await s.fetchLatest(), isNull);
  });

  test('fetchLatest returns null when the network throws', () async {
    final s = service(MockClient((_) async => throw http.ClientException('x')));
    expect(await s.fetchLatest(), isNull);
  });

  test('download writes the file and reports progress up to 1.0', () async {
    final s = service(MockClient.streaming((_, _) async {
      return http.StreamedResponse(
        Stream.fromIterable([
          [1, 2],
          [3, 4],
        ]),
        200,
        contentLength: 4,
      );
    }));
    final seen = <double>[];
    final file = await s.download(_release, onProgress: seen.add);
    expect(file.readAsBytesSync(), [1, 2, 3, 4]);
    expect(seen.last, 1.0);
  });

  test('a download cut halfway leaves no file and throws', () async {
    final s = service(MockClient.streaming((_, _) async {
      Stream<List<int>> body() async* {
        yield [1, 2];
        throw const SocketException('cut');
      }

      return http.StreamedResponse(body(), 200, contentLength: 4);
    }));
    await expectLater(
      s.download(_release, onProgress: (_) {}),
      throwsA(isA<SocketException>()),
    );
    expect(dir.listSync(recursive: true).whereType<File>(), isEmpty);
  });

  test('a non-200 download throws and leaves no file', () async {
    final s = service(MockClient.streaming((_, _) async {
      return http.StreamedResponse(Stream.value([1]), 404);
    }));
    await expectLater(
      s.download(_release, onProgress: (_) {}),
      throwsA(isA<HttpException>()),
    );
    expect(dir.listSync(recursive: true).whereType<File>(), isEmpty);
  });

  test('a download that ends short of the expected size throws', () async {
    final s = service(MockClient.streaming((_, _) async {
      return http.StreamedResponse(Stream.value([1, 2]), 200);
    }));
    await expectLater(
      s.download(_release, onProgress: (_) {}),
      throwsA(isA<HttpException>()),
    );
    expect(dir.listSync(recursive: true).whereType<File>(), isEmpty);
  });

  test('a stalled download times out and leaves no file', () async {
    final s = UpdateService(
      client: MockClient.streaming((_, _) async {
        // Sends two bytes, then goes quiet and never closes.
        final body = StreamController<List<int>>()..add([1, 2]);
        return http.StreamedResponse(body.stream, 200, contentLength: 4);
      }),
      repo: 'a/b',
      cacheDir: dir,
      idleTimeout: const Duration(milliseconds: 50),
    );
    await expectLater(
      s.download(_release, onProgress: (_) {}),
      throwsA(isA<TimeoutException>()),
    );
    expect(dir.listSync(recursive: true).whereType<File>(), isEmpty);
  });

  test('a finished APK of the right size is reused, not downloaded again',
      () async {
    var requests = 0;
    final s = service(MockClient.streaming((_, _) async {
      requests++;
      return http.StreamedResponse(Stream.value([1, 2, 3, 4]), 200);
    }));
    await s.download(_release, onProgress: (_) {});
    final seen = <double>[];
    final file = await s.download(_release, onProgress: seen.add);
    expect(requests, 1);
    expect(file.readAsBytesSync(), [1, 2, 3, 4]);
    expect(seen.last, 1.0);
  });
}
