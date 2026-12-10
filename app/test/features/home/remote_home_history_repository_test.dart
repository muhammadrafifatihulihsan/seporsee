import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:seporsee/core/auth/auth_session.dart';
import 'package:seporsee/core/auth/session_storage.dart';
import 'package:seporsee/core/error/result.dart';
import 'package:seporsee/core/network/api_endpoints.dart';
import 'package:seporsee/core/network/seporsee_api_client.dart';
import 'package:seporsee/features/history/data/remote_history_repository.dart';
import 'package:seporsee/features/history/domain/entities/journal_entry.dart';
import 'package:seporsee/features/home/data/remote_home_repository.dart';
import 'package:seporsee/features/home/domain/entities/home_dashboard.dart';

Map<String, dynamic> _sampleEntryJson({
  String id = '00000000-0000-4000-8000-000000000020',
  int version = 1,
  String mealType = 'breakfast',
  String mediaState = 'active',
}) {
  return <String, dynamic>{
    'entryId': id,
    'changeSeq': '12',
    'saveId': '00000000-0000-4000-8000-000000000021',
    'scanId': '00000000-0000-4000-8000-000000000010',
    'scanRevision': 2,
    'entryVersion': version,
    'mealType': mealType,
    'consumedAt': '2026-12-09T01:15:00.000Z',
    'savedAt': '2026-12-09T01:16:00.000Z',
    'photoExpiresAt': '2026-12-19T01:16:00.000Z',
    'removedAt': null,
    'restoreUntil': null,
    'mediaId': '00000000-0000-4000-8000-000000000050',
    'mediaState': mediaState,
    'scanKind': 'label',
    'productName': 'Susu Kedelai Rendah Gula',
    'consumedServings': '1',
    'sourceAttribution': 'Label kemasan pengguna',
    'consumed': <String, String>{
      'energyKcal': '140',
      'proteinG': '7',
      'carbohydrateG': '15',
      'fatG': '5',
      'sugarG': '6',
      'fibreG': '2',
    },
  };
}

void main() {
  group('RemoteHomeRepository & RemoteHistoryRepository', () {
    test('GET /v1/home menguraikan summary, trend 7 hari, dan latestEntries', () async {
      final now = DateTime.now().toUtc();
      final storage = InMemorySessionStorage(
        initialSession: AuthSession(
          accountId: 'acc-1',
          accessToken: 'tok-1',
          refreshToken: 'ref-1',
          accessExpiresAt: now.add(const Duration(minutes: 15)),
          refreshExpiresAt: now.add(const Duration(days: 30)),
        ),
      );
      final mockClient = MockClient((request) async {
        expect(request.url.path, ApiEndpoints.home);
        return http.Response(
          jsonEncode(<String, dynamic>{
            'date': '2026-12-09',
            'summary': <String, dynamic>{
              'date': '2026-12-09',
              'entryCount': 1,
              'energyEntryCount': 1,
              'proteinEntryCount': 1,
              'carbohydrateEntryCount': 1,
              'fatEntryCount': 1,
              'energyKcal': '140',
              'carbohydrateG': '15',
              'fatG': '5',
              'proteinG': '7',
            },
            'trend': <Map<String, dynamic>>[
              <String, dynamic>{
                'date': '2026-12-09',
                'entryCount': 1,
                'energyEntryCount': 1,
                'proteinEntryCount': 1,
                'carbohydrateEntryCount': 1,
                'fatEntryCount': 1,
                'energyKcal': '140',
                'carbohydrateG': null,
                'fatG': null,
                'proteinG': null,
              },
            ],
            'latestEntries': <Map<String, dynamic>>[_sampleEntryJson()],
          }),
          200,
        );
      });

      final api = SeporseeApiClient(
        baseUri: Uri.parse('http://127.0.0.1:8888'),
        httpClient: mockClient,
        sessionStorage: storage,
      );
      final homeRepo = RemoteHomeRepository(apiClient: api);
      final res = await homeRepo.getHomeDashboard();
      expect(res, isA<Success<HomeDashboardData>>());
      final data = res.valueOrNull!;
      expect(data.summary?.energyKcal, 140);
      expect(data.trend.first.carbohydrateG, isNull);
      expect(data.latestEntries.first.title, 'Susu Kedelai Rendah Gula');
      expect(data.latestEntries.first.consumedNutrients['fibreG'], '2');
    });

    test('History mendukung pagination, edit, remove/restore, sync, dan media 410', () async {
      final now = DateTime.now().toUtc();
      final storage = InMemorySessionStorage(
        initialSession: AuthSession(
          accountId: 'acc-1',
          accessToken: 'tok-1',
          refreshToken: 'ref-1',
          accessExpiresAt: now.add(const Duration(minutes: 15)),
          refreshExpiresAt: now.add(const Duration(days: 30)),
        ),
      );
      const entryId = '00000000-0000-4000-8000-000000000020';

      final mockClient = MockClient((request) async {
        if (request.url.path == ApiEndpoints.journalEntries) {
          return http.Response(
            jsonEncode(<String, dynamic>{
              'entries': <Map<String, dynamic>>[_sampleEntryJson()],
              'nextCursor': 'next-uuid',
            }),
            200,
          );
        }
        if (request.url.path == ApiEndpoints.journalEntryById(entryId) &&
            request.method == 'PATCH') {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          expect(body['expectedVersion'], 1);
          expect(body['mealType'], 'dinner');
          return http.Response(
            jsonEncode(_sampleEntryJson(version: 2, mealType: 'dinner')),
            200,
          );
        }
        if (request.url.path == ApiEndpoints.journalEntryRemovals(entryId)) {
          return http.Response(jsonEncode(_sampleEntryJson(version: 3)), 200);
        }
        if (request.url.path == ApiEndpoints.journalEntryRestorations(entryId)) {
          return http.Response(jsonEncode(_sampleEntryJson(version: 4)), 200);
        }
        if (request.url.path == ApiEndpoints.mediaContent('expired-media')) {
          return http.Response(
            jsonEncode(<String, String>{
              'error': 'MEDIA_EXPIRED',
              'message': 'Foto sudah kedaluwarsa.',
              'requestId': '00000000-0000-4000-8000-000000000099',
            }),
            410,
          );
        }
        if (request.url.path == ApiEndpoints.journalSync) {
          return http.Response(
            jsonEncode(<String, dynamic>{
              'cursor': '15',
              'hasMore': false,
              'entries': <Map<String, dynamic>>[_sampleEntryJson()],
              'deletedEntries': <Map<String, String>>[
                <String, String>{
                  'entryId': 'old-1',
                  'saveId': 's-1',
                  'deletedAt': now.toIso8601String(),
                },
              ],
              'deletedMediaEntryIds': <String>['m-1'],
            }),
            200,
          );
        }
        return http.Response('{}', 404);
      });

      final api = SeporseeApiClient(
        baseUri: Uri.parse('http://127.0.0.1:8888'),
        httpClient: mockClient,
        sessionStorage: storage,
      );
      final repo = RemoteHistoryRepository(apiClient: api);

      final page = await repo.getJournalPage();
      expect(page.valueOrNull?.nextCursor, 'next-uuid');

      final edited = await repo.updateEntry(
        entryId: entryId,
        expectedVersion: 1,
        mealType: JournalMealType.dinner,
      );
      expect(edited.valueOrNull?.mealType, JournalMealType.dinner);
      expect(edited.valueOrNull?.entryVersion, 2);

      final removed = await repo.removeEntryTemporarily(entryId: entryId, expectedVersion: 2);
      expect(removed.valueOrNull?.entryVersion, 3);

      final restored = await repo.restoreRemovedEntry(entryId: entryId, expectedVersion: 3);
      expect(restored.valueOrNull?.entryVersion, 4);

      final expiredMedia = await repo.downloadPrivateMedia('expired-media');
      expect(expiredMedia, isA<Success<Uint8List?>>());
      expect(expiredMedia.valueOrNull, isNull);

      final synced = await repo.syncDelta(afterCursor: 0);
      expect(synced.valueOrNull?.cursor, 15);
      expect(synced.valueOrNull?.deletedEntryIds, <String>['old-1']);
      expect(synced.valueOrNull?.deletedMediaEntryIds, <String>['m-1']);
    });
  });
}
