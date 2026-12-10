import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:seporsee/core/auth/auth_session.dart';
import 'package:seporsee/core/auth/session_storage.dart';
import 'package:seporsee/core/error/result.dart';
import 'package:seporsee/core/network/api_endpoints.dart';
import 'package:seporsee/core/network/seporsee_api_client.dart';
import 'package:seporsee/features/auth/data/google_id_token_provider.dart';
import 'package:seporsee/features/auth/data/remote_auth_repository.dart';
import 'package:seporsee/features/auth/data/remote_legal_repository.dart';
import 'package:seporsee/features/profile/data/remote_profile_repository.dart';
import 'package:seporsee/features/profile/domain/entities/user_profile.dart';
import 'package:uuid/uuid.dart';

Map<String, dynamic> _profilePayload({
  String nickname = 'Rafi Demo',
  int onboardingStep = 1,
  bool googleLinked = false,
}) {
  return <String, dynamic>{
    'accountId': '11111111-1111-4111-8111-111111111111',
    'email': 'rafi@seporsee.id',
    'nickname': nickname,
    'emailVerifiedAt': '2026-12-01T00:00:00.000Z',
    'hasPassword': true,
    'googleLinked': googleLinked,
    'focuses': <String>['daily-nutrition', 'local-foods'],
    'allergies': <String, dynamic>{
      'status': 'reported',
      'known': <String>['peanut', 'soy'],
      'custom': <String>['Wijen'],
    },
    'explanationStyle': 'concise',
    'showHomeSummary': true,
    'onboardingStep': onboardingStep,
  };
}

void main() {
  group('RemoteProfileRepository', () {
    test('memuat profil, data-summary, update preferensi, dan hapus akun HAPUS AKUN', () async {
      final now = DateTime.now().toUtc();
      final sessionStorage = InMemorySessionStorage(
        initialSession: AuthSession(
          accountId: '11111111-1111-4111-8111-111111111111',
          accessToken: 'token-1',
          refreshToken: 'refresh-1',
          accessExpiresAt: now.add(const Duration(minutes: 15)),
          refreshExpiresAt: now.add(const Duration(days: 30)),
        ),
      );
      final prefs = InMemoryAppPreferencesStorage();

      final mockClient = MockClient((request) async {
        switch (request.url.path) {
          case ApiEndpoints.me:
            return http.Response(jsonEncode(_profilePayload(onboardingStep: 4)), 200);
          case ApiEndpoints.meDataSummary:
            return http.Response(
              jsonEncode(<String, dynamic>{
                'journalEntryCount': 5,
                'activeMediaCount': 2,
                'expiredMediaCount': 1,
                'earliestMediaExpiresAt': now.add(const Duration(days: 3)).toIso8601String(),
                'conversationCount': 3,
              }),
              200,
            );
          case ApiEndpoints.legalCurrent:
            return http.Response(
              jsonEncode(<String, dynamic>{
                'terms': <String, String>{
                  'version': 'v1',
                  'effectiveDate': '2026-12-01',
                  'title': 'Syarat',
                  'body': 'Isi',
                },
                'privacy': <String, String>{
                  'version': 'v1',
                  'effectiveDate': '2026-12-01',
                  'title': 'Privasi',
                  'body': 'Isi',
                },
              }),
              200,
            );
          case ApiEndpoints.mePreferences:
            final body = jsonDecode(request.body) as Map<String, dynamic>;
            expect(body['onboardingStep'], 2);
            expect(body['focuses'], <String>['daily-nutrition']);
            return http.Response(jsonEncode(_profilePayload(onboardingStep: 2)), 200);
          case ApiEndpoints.meDeletions:
            final body = jsonDecode(request.body) as Map<String, dynamic>;
            expect(body['confirmation'], 'HAPUS AKUN');
            expect(body['password'], 'sandi-panjang-aman-2026');
            return http.Response(
              jsonEncode(<String, dynamic>{
                'receiptToken': 'rcpt-123',
                'status': 'completed',
                'requestedAt': now.toIso8601String(),
                'completedAt': now.toIso8601String(),
                'expiresAt': now.add(const Duration(days: 7)).toIso8601String(),
              }),
              202,
            );
        }
        return http.Response('{}', 404);
      });

      final apiClient = SeporseeApiClient(
        baseUri: Uri.parse('http://127.0.0.1:8888'),
        httpClient: mockClient,
        sessionStorage: sessionStorage,
      );
      final legalRepo = RemoteLegalRepository(apiClient: apiClient);
      final authRepo = RemoteAuthRepository(
        apiClient: apiClient,
        sessionStorage: sessionStorage,
        preferencesStorage: prefs,
        legalRepository: legalRepo,
        googleIdTokenProvider: const UnconfiguredGoogleIdTokenProvider(),
        uuid: const Uuid(),
      );
      final profileRepo = RemoteProfileRepository(
        apiClient: apiClient,
        authRepository: authRepo,
        legalRepository: legalRepo,
        sessionStorage: sessionStorage,
        preferencesStorage: prefs,
      );

      final loaded = await profileRepo.getProfile();
      expect(loaded, isA<Success<UserProfile>>());
      final profile = loaded.valueOrNull!;
      expect(profile.displayName, 'Rafi Demo');
      expect(profile.hasPassword, isTrue);
      expect(profile.googleLinked, isFalse);
      expect(profile.allergies, <String>['Kacang tanah', 'Kedelai', 'Wijen']);
      expect(profile.dataSummary?.journalEntryCount, 5);
      expect(profile.dataSummary?.activeMediaCount, 2);

      final savedStep = await profileRepo.saveOnboardingProgress(
        focuses: const <NutritionFocus>[NutritionFocus.dailyNutrition],
        onboardingStep: 2,
      );
      expect(savedStep, isA<Success<UserProfile>>());
      expect(savedStep.valueOrNull?.onboardingStep, 2);

      final deleted = await profileRepo.deleteAccount(
        confirmationPhrase: 'HAPUS AKUN',
        password: 'sandi-panjang-aman-2026',
      );
      expect(deleted, isA<Success<UserProfile>>());
      expect(deleted.valueOrNull?.sessionStatus, ProfileSessionStatus.deleted);
      expect(deleted.valueOrNull?.deletionReceipt?.receiptToken, 'rcpt-123');
      expect(await sessionStorage.readSession(), isNull);
    });
  });
}
