import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:my_library/data/metadata/book_scraper_source.dart';
import 'package:my_library/data/metadata/device_credentials.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MemoryCredentials implements DeviceCredentials {
  _MemoryCredentials({this.token});

  String? token;

  @override
  Future<String> deviceId() async => '11111111-2222-4333-8444-555555555555';

  @override
  Future<String?> readToken() async => token;

  @override
  Future<void> saveToken(String value) async => token = value;

  @override
  Future<void> clearToken() async => token = null;
}

http.Response _json(Object body, int status) => http.Response(
  jsonEncode(body),
  status,
  headers: const {'content-type': 'application/json; charset=utf-8'},
);

void main() {
  test('a new install enrols once, then sends its token', () async {
    final calls = <String>[];
    final auth = <String?>[];
    final store = _MemoryCredentials();
    final source = BookScraperSource(
      baseUrl: 'https://example.test',
      credentials: store,
      client: MockClient((request) async {
        calls.add('${request.method} ${request.url.path}');
        auth.add(request.headers['Authorization']);
        if (request.url.path.endsWith('/devices')) {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          expect(body['device_id'], '11111111-2222-4333-8444-555555555555');
          return _json({'token': 'tok-1'}, 201);
        }
        return _json({'message': 'queued'}, 202);
      }),
    );

    await source.suggest(title: 'One');
    await source.suggest(title: 'Two');

    expect(calls, [
      'POST /api/v1/devices',
      'POST /api/v1/books/suggestions',
      'POST /api/v1/books/suggestions',
    ]);
    expect(auth, [null, 'Bearer tok-1', 'Bearer tok-1']);
    expect(store.token, 'tok-1');
  });

  test('a token the service no longer accepts is replaced', () async {
    final store = _MemoryCredentials(token: 'old');
    final auth = <String?>[];
    final source = BookScraperSource(
      baseUrl: 'https://example.test',
      credentials: store,
      client: MockClient((request) async {
        auth.add(request.headers['Authorization']);
        if (request.url.path.endsWith('/devices')) {
          return _json({'token': 'fresh'}, 201);
        }
        return request.headers['Authorization'] == 'Bearer fresh'
            ? _json({'message': 'queued'}, 202)
            : _json({'message': 'Unauthenticated.'}, 401);
      }),
    );

    final message = await source.suggest(title: 'Book');

    expect(message, 'queued');
    expect(store.token, 'fresh');
    expect(auth, ['Bearer old', null, 'Bearer fresh']);
  });

  test('a token set at build time is used and never replaced', () async {
    final store = _MemoryCredentials();
    final paths = <String>[];
    final source = BookScraperSource(
      baseUrl: 'https://example.test',
      token: 'fixed',
      credentials: store,
      client: MockClient((request) async {
        paths.add(request.url.path);
        expect(request.headers['Authorization'], 'Bearer fixed');
        return _json({'message': 'queued'}, 202);
      }),
    );

    await source.suggest(title: 'Book');

    expect(paths, ['/api/v1/books/suggestions']);
  });

  test('a refused enrolment surfaces as a failure', () async {
    final source = BookScraperSource(
      baseUrl: 'https://example.test',
      credentials: _MemoryCredentials(),
      client: MockClient(
        (_) async =>
            _json({'message': 'This device cannot submit books.'}, 403),
      ),
    );

    expect(() => source.suggest(title: 'Book'), throwsA(isA<Exception>()));
  });

  group('PreferencesDeviceCredentials', () {
    test('keeps the same id and the saved token', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final store = PreferencesDeviceCredentials(prefs);

      final id = await store.deviceId();
      expect(
        id,
        matches(
          RegExp(
            r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
          ),
        ),
      );
      expect(await store.deviceId(), id);

      expect(await store.readToken(), isNull);
      await store.saveToken('abc');
      expect(await store.readToken(), 'abc');
      await store.clearToken();
      expect(await store.readToken(), isNull);
    });
  });
}
