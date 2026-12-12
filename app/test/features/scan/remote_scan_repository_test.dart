import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:seporsee/core/auth/auth_session.dart';
import 'package:seporsee/core/auth/journal_revision_cache.dart';
import 'package:seporsee/core/auth/session_storage.dart';
import 'package:seporsee/core/error/result.dart';
import 'package:seporsee/core/network/api_endpoints.dart';
import 'package:seporsee/core/network/seporsee_api_client.dart';
import 'package:seporsee/features/history/domain/entities/journal_entry.dart';
import 'package:seporsee/features/scan/data/remote_scan_repository.dart';
import 'package:seporsee/features/scan/domain/entities/scan_models.dart';
import 'package:uuid/uuid.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('revisi jurnal yang sama dibaca lokal, revisi lain dan logout kembali ke API', () async {
    FlutterSecureStorage.setMockInitialValues({});
    final cache = JournalRevisionCache(const FlutterSecureStorage());
    final storage = SecureSessionStorage(journalRevisionCache: cache);
    final now = DateTime.now().toUtc();
    await storage.writeSession(
      AuthSession(
        accountId: 'owner',
        accessToken: 'token',
        refreshToken: 'refresh',
        accessExpiresAt: now.add(const Duration(minutes: 15)),
        refreshExpiresAt: now.add(const Duration(days: 7)),
      ),
    );
    var apiReads = 0;
    final api = SeporseeApiClient(
      baseUri: Uri.parse('https://example.invalid'),
      sessionStorage: storage,
      httpClient: MockClient((request) async {
        apiReads++;
        final revision = int.parse(request.url.queryParameters['revision']!);
        return http.Response(
          jsonEncode({
            'kind': 'meal',
            'scanId': 'scan',
            'revision': revision,
            'status': 'confirmed',
            'meal': {'title': 'Nasi'},
            'result': {
              'consumed': {'energyKcal': '${revision * 100}'},
            },
          }),
          200,
        );
      }),
    );
    RemoteScanRepository repository() => RemoteScanRepository(
      apiClient: api,
      uuid: const Uuid(),
      revisionCache: cache,
      readAccountId: () => 'owner',
    );
    Future<String?> read(int revision) async {
      final result = await repository().getMealRevision(scanId: 'scan', revision: revision);
      return result.valueOrNull?.result?.consumed['energyKcal'];
    }

    expect(await read(2), '200');
    expect(await read(2), '200');
    expect(apiReads, 1);
    expect(await cache.read('other', 'scan', 2), isNull);
    expect(await read(3), '300');
    expect(await read(2), '200');
    expect(apiReads, 2);
    await storage.clearSession();
    expect(await cache.read('owner', 'scan', 2), isNull);
  });

  group('RemoteScanRepository', () {
    test('alur meal scan: upload raw binary -> scans -> confirm -> saveToJournal', () async {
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
      const scanId = '00000000-0000-4000-8000-000000000101';
      const mediaId = '00000000-0000-4000-8000-000000000201';
      var journalPhotoUploaded = false;
      Map<String, dynamic>? firstJournalRequest;

      final mockClient = MockClient((request) async {
        if (request.url.path == ApiEndpoints.mediaUploads) {
          final purpose = request.url.queryParameters['purpose'];
          if (purpose == 'journal_photo') {
            journalPhotoUploaded = true;
          }
          return http.Response(
            jsonEncode(<String, dynamic>{
              'mediaId': mediaId,
              'purpose': purpose,
              'contentType': 'image/jpeg',
              'byteSize': 4,
              'expiresAt': now.add(const Duration(hours: 2)).toIso8601String(),
            }),
            201,
          );
        }
        if (request.url.path == ApiEndpoints.scans) {
          return http.Response(
            jsonEncode(<String, dynamic>{
              'scanId': scanId,
              'revision': 1,
              'kind': 'meal',
              'status': 'needs_confirmation',
              'mediaId': mediaId,
              'meal': <String, dynamic>{
                'title': 'Tempe Goreng',
                'portionSize': 'medium',
                'portionSummary': 'Porsi sedang (~200 g)',
                'cookingMethod': 'fried',
                'components': <Map<String, dynamic>>[],
              },
              'candidates': <Map<String, dynamic>>[
                <String, dynamic>{
                  'catalogItemId': '00000000-0000-4000-8000-000000000301',
                  'name': 'Tempe Goreng',
                  'preparation': 'fried',
                  'estimatedGrams': 100,
                  'confidence': 'high',
                  'origin': 'local-catalog-matcher',
                },
              ],
              'result': null,
            }),
            201,
          );
        }
        if (request.url.path == ApiEndpoints.scanConfirmations(scanId)) {
          return http.Response(
            jsonEncode(<String, dynamic>{
              'scanId': scanId,
              'revision': 2,
              'kind': 'meal',
              'status': 'confirmed',
              'mediaId': mediaId,
              'meal': <String, dynamic>{
                'title': 'Tempe Goreng',
                'portionSize': 'medium',
                'portionSummary': 'Porsi sedang (~100 g)',
                'cookingMethod': 'fried',
                'components': <Map<String, dynamic>>[
                  <String, dynamic>{
                    'catalogItemId': '00000000-0000-4000-8000-000000000301',
                    'preparation': 'fried',
                    'grams': 100,
                  },
                ],
              },
              'candidates': <Map<String, dynamic>>[],
              'result': <String, dynamic>{
                'source': 'TKPI 2020',
                'calculationVersion': 1,
                'completeness': 'complete',
                'totalGrams': 100,
                'portionSummary': 'Porsi sedang (~100 g)',
                'consumed': <String, String>{
                  'energyKcal': '225',
                  'proteinG': '15',
                  'carbohydrateG': '10',
                  'fatG': '14',
                  'fibreG': '3.2',
                },
                'energyRangeKcal': <String, String>{'min': '200', 'max': '250'},
                'variationLabel': 'Goreng',
                'fiberLevel': 'adequate',
                'sodiumLevel': 'low',
                'missingNutrients': <String>[],
                'allergens': <String>['soy'],
                'calculationNotes': <String>['Dihitung deterministik dari TKPI.'],
                'sources': <Map<String, String>>[
                  <String, String>{'code': 'TKPI', 'version': '2020', 'title': 'TKPI Kemenkes'},
                ],
              },
            }),
            201,
          );
        }
        if (request.url.path == ApiEndpoints.journalEntries) {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          expect(body['scanId'], scanId);
          expect(body['scanRevision'], 2);
          expect(body['mealType'], 'lunch');
          expect((body['saveId'] as String).length, greaterThan(10));
          if (firstJournalRequest == null) {
            firstJournalRequest = body;
            return http.Response('{"error":"SERVICE_UNAVAILABLE","message":"Coba lagi."}', 503);
          }
          expect(body, firstJournalRequest);
          return http.Response(
            jsonEncode(<String, dynamic>{
              'entryId': '00000000-0000-4000-8000-000000000401',
              'changeSeq': '1',
              'saveId': body['saveId'],
              'scanId': scanId,
              'scanRevision': 2,
              'entryVersion': 1,
              'mealType': 'lunch',
              'consumedAt': now.toIso8601String(),
              'savedAt': now.toIso8601String(),
              'photoExpiresAt': now.add(const Duration(days: 10)).toIso8601String(),
              'removedAt': null,
              'restoreUntil': null,
              'mediaId': null,
              'mediaState': 'none',
              'scanKind': 'meal',
              'productName': 'Tempe Goreng',
              'consumedServings': 'Porsi sedang (~100 g)',
              'sourceAttribution': 'TKPI 2020',
              'consumed': <String, String>{'energyKcal': '225'},
            }),
            201,
          );
        }
        return http.Response('{}', 404);
      });

      final api = SeporseeApiClient(
        baseUri: Uri.parse('http://127.0.0.1:8888'),
        httpClient: mockClient,
        sessionStorage: storage,
      );
      final repo = RemoteScanRepository(apiClient: api, uuid: const Uuid());
      final photo = ScanCapturedPhoto(
        bytes: Uint8List.fromList(<int>[0xFF, 0xD8, 0xFF, 0xD9]),
        contentType: 'image/jpeg',
        fileName: 'tempe.jpg',
      );

      final uploaded = await repo.uploadScanDraftMedia(
        bytes: photo.bytes,
        contentType: photo.contentType,
      );
      expect(uploaded.valueOrNull?.mediaId, mediaId);

      final draft = await repo.createMealScan(
        portionSize: ScanPortionSize.medium,
        cookingMethod: ScanCookingMethod.fried,
        mediaId: mediaId,
      );
      expect(draft.valueOrNull?.candidates.length, 1);

      final confirmed = await repo.confirmMealScan(
        scanId: scanId,
        expectedRevision: 1,
        title: 'Tempe Goreng',
        portionSize: ScanPortionSize.medium,
        cookingMethod: ScanCookingMethod.fried,
        components: <MealComponentInput>[draft.valueOrNull!.candidates.first.toComponentInput()],
      );
      expect(confirmed.valueOrNull?.result?.consumed['fibreG'], '3.2');

      final firstSave = await repo.saveToJournal(
        scanId: scanId,
        scanRevision: 2,
        mealType: JournalMealType.lunch,
      );
      expect(firstSave, isA<Failure<JournalEntry>>());
      final saved = await repo.saveToJournal(
        scanId: scanId,
        scanRevision: 2,
        mealType: JournalMealType.lunch,
        photo: photo,
      );
      expect(saved, isA<Success<JournalEntry>>());
      expect(journalPhotoUploaded, isTrue);
    });
  });
}
