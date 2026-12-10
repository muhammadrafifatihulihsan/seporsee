import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:seporsee/core/auth/auth_session.dart';
import 'package:seporsee/core/auth/session_storage.dart';
import 'package:seporsee/core/error/app_exception.dart';
import 'package:seporsee/core/network/api_endpoints.dart';
import 'package:seporsee/core/network/seporsee_api_client.dart';

AuthSession _session({
  required String accessToken,
  required String refreshToken,
  Duration accessTtl = const Duration(minutes: 15),
  Duration refreshTtl = const Duration(days: 30),
}) {
  final now = DateTime.now().toUtc();
  return AuthSession(
    accountId: '00000000-0000-4000-8000-000000000001',
    accessToken: accessToken,
    refreshToken: refreshToken,
    accessExpiresAt: now.add(accessTtl),
    refreshExpiresAt: now.add(refreshTtl),
  );
}

void main() {
  group('SeporseeApiClient', () {
    test('melakukan single-flight refresh hanya sekali untuk dua permintaan 401 paralel', () async {
      final storage = InMemorySessionStorage(
        initialSession: _session(accessToken: 'old-access', refreshToken: 'old-refresh'),
      );
      var refreshCalls = 0;
      AuthSession? updated;

      final mockClient = MockClient((request) async {
        if (request.url.path == ApiEndpoints.authRefresh) {
          refreshCalls++;
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          expect(body['refreshToken'], 'old-refresh');
          await Future<void>.delayed(const Duration(milliseconds: 20));
          return http.Response(
            jsonEncode(
              _session(accessToken: 'new-access', refreshToken: 'new-refresh').toJson(),
            ),
            200,
          );
        }

        final auth = request.headers['authorization'];
        if (auth == 'Bearer old-access') {
          return http.Response(
            jsonEncode(<String, String>{
              'error': 'UNAUTHORIZED',
              'message': 'Sesi tidak valid.',
              'requestId': '00000000-0000-4000-8000-000000000099',
            }),
            401,
          );
        }
        expect(auth, 'Bearer new-access');
        return http.Response(jsonEncode(<String, String>{'ok': request.url.path}), 200);
      });

      final api = SeporseeApiClient(
        baseUri: Uri.parse('http://127.0.0.1:8888'),
        httpClient: mockClient,
        sessionStorage: storage,
        onSessionUpdated: (session) => updated = session,
      );

      final results = await Future.wait<Map<String, dynamic>>([
        api.getJson(ApiEndpoints.me),
        api.getJson(ApiEndpoints.home),
      ]);

      expect(refreshCalls, 1);
      expect(results[0]['ok'], ApiEndpoints.me);
      expect(results[1]['ok'], ApiEndpoints.home);
      expect(updated?.accessToken, 'new-access');
      expect((await storage.readSession())?.refreshToken, 'new-refresh');
    });

    test('menghapus sesi dan memanggil onSessionExpired saat refresh ditolak 401', () async {
      final storage = InMemorySessionStorage(
        initialSession: _session(accessToken: 'stale', refreshToken: 'revoked'),
      );
      var expiredCalled = false;

      final mockClient = MockClient((request) async {
        return http.Response(
          jsonEncode(<String, String>{
            'error': 'UNAUTHORIZED',
            'message': 'Sesi tidak valid.',
            'requestId': '00000000-0000-4000-8000-000000000098',
          }),
          401,
        );
      });

      final api = SeporseeApiClient(
        baseUri: Uri.parse('http://127.0.0.1:8888'),
        httpClient: mockClient,
        sessionStorage: storage,
        onSessionExpired: () => expiredCalled = true,
      );

      await expectLater(
        api.getJson(ApiEndpoints.me),
        throwsA(isA<ApiException>().having((e) => e.isUnauthorized, 'isUnauthorized', isTrue)),
      );
      expect(expiredCalled, isTrue);
      expect(await storage.readSession(), isNull);
    });

    test('memetakan amplop galat Fastify ke ApiException terstruktur', () async {
      final storage = InMemorySessionStorage();
      final mockClient = MockClient((request) async {
        return http.Response(
          jsonEncode(<String, String>{
            'error': 'WEAK_PASSWORD',
            'message': 'Kata sandi ini pernah bocor.',
            'requestId': '00000000-0000-4000-8000-000000000097',
          }),
          400,
        );
      });

      final api = SeporseeApiClient(
        baseUri: Uri.parse('http://127.0.0.1:8888'),
        httpClient: mockClient,
        sessionStorage: storage,
      );

      await expectLater(
        api.postJson(ApiEndpoints.authRegister, body: <String, String>{}, authenticated: false),
        throwsA(
          isA<ApiException>()
              .having((e) => e.statusCode, 'statusCode', 400)
              .having((e) => e.isWeakPassword, 'isWeakPassword', isTrue)
              .having((e) => e.message, 'message', 'Kata sandi ini pernah bocor.')
              .having((e) => e.requestId, 'requestId', '00000000-0000-4000-8000-000000000097'),
        ),
      );
    });

    test('mengunggah raw binary JPEG dengan query parameters dan Bearer header', () async {
      final storage = InMemorySessionStorage(
        initialSession: _session(accessToken: 'valid-token', refreshToken: 'valid-refresh'),
      );
      final mockClient = MockClient((request) async {
        expect(request.url.path, ApiEndpoints.mediaUploads);
        expect(request.url.queryParameters['purpose'], 'scan_draft');
        expect(request.headers['content-type'], 'image/jpeg');
        expect(request.headers['authorization'], 'Bearer valid-token');
        expect(request.bodyBytes, Uint8List.fromList(<int>[0xFF, 0xD8, 0xFF, 0xD9]));
        return http.Response(jsonEncode(<String, String>{'mediaId': 'm-1'}), 201);
      });

      final api = SeporseeApiClient(
        baseUri: Uri.parse('http://127.0.0.1:8888'),
        httpClient: mockClient,
        sessionStorage: storage,
      );

      final result = await api.uploadBinary(
        ApiEndpoints.mediaUploads,
        bytes: Uint8List.fromList(<int>[0xFF, 0xD8, 0xFF, 0xD9]),
        contentType: 'image/jpeg',
        queryParameters: const <String, String>{'purpose': 'scan_draft'},
      );
      expect(result['mediaId'], 'm-1');
    });

    test('menguraikan stream SSE status, delta, dan done dari endpoint asisten', () async {
      final storage = InMemorySessionStorage(
        initialSession: _session(accessToken: 'valid-token', refreshToken: 'valid-refresh'),
      );
      const ssePayload =
          'event: status\n'
          'data: {"stage":"retrieving","message":"Mencari..."}\n\n'
          'event: delta\n'
          'data: {"index":0,"text":"Tempe rebus "}\n\n'
          'event: done\n'
          'data: {"assistantMessage":{"id":"a-1"}}\n\n';

      final mockClient = MockClient.streaming((request, bodyStream) async {
        expect(request.headers['accept'], 'text/event-stream');
        expect(request.headers['authorization'], 'Bearer valid-token');
        return http.StreamedResponse(
          Stream<List<int>>.value(utf8.encode(ssePayload)),
          200,
          headers: const <String, String>{'content-type': 'text/event-stream'},
        );
      });

      final api = SeporseeApiClient(
        baseUri: Uri.parse('http://127.0.0.1:8888'),
        httpClient: mockClient,
        sessionStorage: storage,
      );

      final events = await api
          .streamPostSse(
            ApiEndpoints.conversationMessagesStream('conv-1'),
            body: const <String, String>{'mode': 'consultation', 'message': 'Halo'},
          )
          .toList();

      expect(events.length, 3);
      expect(events[0].event, 'status');
      expect(events[0].jsonData?['stage'], 'retrieving');
      expect(events[1].event, 'delta');
      expect(events[1].jsonData?['text'], 'Tempe rebus ');
      expect(events[2].event, 'done');
      expect((events[2].jsonData?['assistantMessage'] as Map<String, dynamic>)['id'], 'a-1');
    });
  });
}
