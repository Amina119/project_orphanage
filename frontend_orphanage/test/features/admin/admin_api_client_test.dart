import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:frontend_orphanage/core/network/api_client.dart';
import 'package:frontend_orphanage/core/strings/app_strings.dart';
import 'package:frontend_orphanage/features/admin/data/admin_api_client.dart';
import 'package:frontend_orphanage/features/admin/data/auth_session.dart';
import 'package:frontend_orphanage/features/admin/data/token_store.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// A fake admin API: `/stats` accepts only [validToken]; `/auth/refresh`
/// answers with [refreshAnswer] after a short delay.
class FakeServer {
  String validToken = 'new-token';
  int refreshCalls = 0;
  http.Response Function() refreshAnswer = () =>
      http.Response(jsonEncode({'access_token': 'new-token'}), 200);
  final List<String?> statsAuth = [];

  Future<http.Response> handle(http.Request request) async {
    final auth = request.headers['Authorization'];
    if (request.url.path == '/api/admin/auth/refresh') {
      refreshCalls++;
      await Future<void>.delayed(const Duration(milliseconds: 20));
      return auth == 'Bearer refresh-token'
          ? refreshAnswer()
          : http.Response('{"error":"x"}', 401);
    }
    statsAuth.add(auth);
    return auth == 'Bearer $validToken'
        ? http.Response('{"ok":true}', 200)
        : http.Response('{"error":"Votre session a expiré."}', 401);
  }
}

void main() {
  late FakeServer server;
  late MemoryRefreshTokenStore store;
  late AuthSession session;
  late AdminApiClient client;
  late int expiredCalls;

  setUp(() async {
    server = FakeServer();
    store = MemoryRefreshTokenStore();
    final api = ApiClient(
      httpClient: MockClient(server.handle),
      baseUrl: 'http://api.test',
    );
    session = AuthSession(api: api, store: store);
    expiredCalls = 0;
    session.onExpired = () => expiredCalls++;
    client = AdminApiClient(api, session);
    await session.start(accessToken: 'old-token', refreshToken: 'refresh-token');
  });

  test('a valid token is sent as Bearer, no refresh', () async {
    server.validToken = 'old-token';
    expect(await client.get('/stats'), {'ok': true});
    expect(server.statsAuth, ['Bearer old-token']);
    expect(server.refreshCalls, 0);
  });

  test('a 401 triggers one refresh, then the request is retried', () async {
    final result = await client.get('/stats');

    expect(result, {'ok': true});
    expect(server.refreshCalls, 1);
    expect(server.statsAuth, ['Bearer old-token', 'Bearer new-token']);
    expect(session.accessToken, 'new-token');
  });

  test('a failed refresh logs out with "Session expirée"', () async {
    server.refreshAnswer = () => http.Response('{"error":"expired"}', 401);

    await expectLater(
      client.get('/stats'),
      throwsA(
        isA<ApiException>().having(
          (e) => e.message,
          'message',
          AppStrings.adminSessionExpired,
        ),
      ),
    );
    expect(expiredCalls, 1);
    expect(store.token, isNull);
    expect(session.accessToken, isNull);
  });

  test('parallel 401s share a single refresh', () async {
    final results = await Future.wait([
      client.get('/stats'),
      client.get('/stats'),
      client.get('/stats'),
    ]);

    expect(results, everyElement({'ok': true}));
    expect(server.refreshCalls, 1);
  });

  test('a request failing after another one refreshed reuses the new token', () async {
    await client.get('/stats'); // refreshes once
    server.validToken = 'new-token';
    await client.get('/stats');
    expect(server.refreshCalls, 1);
  });

  test('still 401 with a fresh token (deactivated) ends the session', () async {
    server.validToken = 'never-valid';

    await expectLater(client.get('/stats'), throwsA(isA<ApiException>()));
    expect(server.refreshCalls, 1);
    expect(expiredCalls, 1);
  });

  test('a network error during refresh keeps the session', () async {
    final api = ApiClient(
      httpClient: MockClient((request) async {
        if (request.url.path.endsWith('/refresh')) {
          throw http.ClientException('offline');
        }
        return http.Response('{"error":"x"}', 401);
      }),
      baseUrl: 'http://api.test',
    );
    final s = AuthSession(api: api, store: store)..onExpired = () => expiredCalls++;
    await s.start(accessToken: 'old-token', refreshToken: 'refresh-token');

    await expectLater(
      AdminApiClient(api, s).get('/stats'),
      throwsA(isA<ApiException>().having((e) => e.isNetworkError, 'network', true)),
    );
    expect(expiredCalls, 0);
    expect(store.token, 'refresh-token');
  });
}
