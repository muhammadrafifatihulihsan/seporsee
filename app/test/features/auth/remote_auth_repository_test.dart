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
import 'package:seporsee/features/auth/domain/entities/auth_registration.dart';
import 'package:seporsee/features/splash/data/remote_splash_startup_repository.dart';
import 'package:seporsee/features/splash/domain/entities/splash_startup_outcome.dart';
import 'package:uuid/uuid.dart';

final class _FakeGoogleTokenProvider implements GoogleIdTokenProvider {
  _FakeGoogleTokenProvider(this.idToken);

  final String? idToken;
  String? receivedNonce;

  @override
  Future<String?> requestIdToken({required String nonce}) async {
    receivedNonce = nonce;
    return idToken;
  }
}

void main() {
  group('RemoteAuthRepository & RemoteSplashStartupRepository', () {
    for (final step in [1, 2, 4, null]) {
      test('Google registration returns the stored onboarding step $step', () async {
        final storage = InMemorySessionStorage();
        final now = DateTime.now().toUtc();
        final apiClient = SeporseeApiClient(
          baseUri: Uri.parse('http://127.0.0.1:8888'),
          httpClient: MockClient((request) async {
            switch (request.url.path) {
              case ApiEndpoints.authGoogleChallenges:
                return http.Response(
                  '{"challengeId":"google-challenge","nonce":"test-nonce"}',
                  201,
                );
              case ApiEndpoints.authGoogle:
                return http.Response(
                  jsonEncode(
                    AuthSession(
                      accountId: 'google-account',
                      accessToken: 'google-access',
                      refreshToken: 'google-refresh',
                      accessExpiresAt: now.add(const Duration(minutes: 15)),
                      refreshExpiresAt: now.add(const Duration(days: 30)),
                    ).toJson(),
                  ),
                  step == 1 ? 201 : 200,
                );
              case ApiEndpoints.me:
                expect(request.headers['authorization'], 'Bearer google-access');
                return step == null
                    ? http.Response('{}', 503)
                    : http.Response(jsonEncode({'onboardingStep': step}), 200);
            }
            fail('Unexpected request: ${request.url.path}');
          }),
          sessionStorage: storage,
        );
        final repo = RemoteAuthRepository(
          apiClient: apiClient,
          sessionStorage: storage,
          preferencesStorage: InMemoryAppPreferencesStorage(),
          legalRepository: RemoteLegalRepository(apiClient: apiClient),
          googleIdTokenProvider: _FakeGoogleTokenProvider('fake-id-token'),
          uuid: const Uuid(),
        );
        final result = await repo.registerWithGoogle(
          legalConsent: AuthLegalConsent(
            termsVersion: 'test-terms',
            privacyVersion: 'test-privacy',
            acceptedAt: now,
          ),
        );
        expect(result, isA<Success<AuthRegistrationResult>>());
        expect(result.valueOrNull?.onboardingStep, step);
        expect((await storage.readSession())?.accountId, 'google-account');
      });
    }

    test(
      'alur lengkap register -> resend -> verify menyimpan sesi dan memakai challengeId',
      () async {
        final sessionStorage = InMemorySessionStorage();
        final prefs = InMemoryAppPreferencesStorage();
        final now = DateTime.now().toUtc();

        final mockClient = MockClient((request) async {
          switch (request.url.path) {
            case ApiEndpoints.legalCurrent:
              return http.Response(
                jsonEncode(<String, dynamic>{
                  'terms': <String, String>{
                    'version': '2026-12-terms',
                    'effectiveDate': '2026-12-01',
                    'title': 'Syarat & Ketentuan',
                    'body': 'Isi ketentuan aktif.',
                  },
                  'privacy': <String, String>{
                    'version': '2026-12-privacy',
                    'effectiveDate': '2026-12-01',
                    'title': 'Kebijakan Privasi',
                    'body': 'Isi privasi aktif.',
                  },
                }),
                200,
              );
            case ApiEndpoints.authRegister:
              final body = jsonDecode(request.body) as Map<String, dynamic>;
              expect(body['termsVersion'], '2026-12-terms');
              expect(body['privacyVersion'], '2026-12-privacy');
              return http.Response(
                jsonEncode(<String, String>{
                  'challengeId': '11111111-1111-4111-8111-111111111111',
                  'expiresAt': now.add(const Duration(minutes: 10)).toIso8601String(),
                }),
                202,
              );
            case ApiEndpoints.authEmailResend:
              final body = jsonDecode(request.body) as Map<String, dynamic>;
              expect(body['challengeId'], '11111111-1111-4111-8111-111111111111');
              expect((body['operationId'] as String).length, greaterThan(10));
              return http.Response(
                jsonEncode(<String, String>{
                  'challengeId': '22222222-2222-4222-8222-222222222222',
                  'email': 'rafi@seporsee.id',
                  'expiresAt': now.add(const Duration(minutes: 10)).toIso8601String(),
                  'resendAvailableAt': now.add(const Duration(seconds: 60)).toIso8601String(),
                }),
                202,
              );
            case ApiEndpoints.authEmailVerify:
              final body = jsonDecode(request.body) as Map<String, dynamic>;
              expect(body['challengeId'], '22222222-2222-4222-8222-222222222222');
              expect(body['code'], '123456');
              return http.Response(
                jsonEncode(
                  AuthSession(
                    accountId: '33333333-3333-4333-8333-333333333333',
                    accessToken: 'acc-1',
                    refreshToken: 'ref-1',
                    accessExpiresAt: now.add(const Duration(minutes: 15)),
                    refreshExpiresAt: now.add(const Duration(days: 30)),
                  ).toJson(),
                ),
                200,
              );
          }
          return http.Response('{}', 404);
        });

        final apiClient = SeporseeApiClient(
          baseUri: Uri.parse('http://127.0.0.1:8888'),
          httpClient: mockClient,
          sessionStorage: sessionStorage,
        );
        final repo = RemoteAuthRepository(
          apiClient: apiClient,
          sessionStorage: sessionStorage,
          preferencesStorage: prefs,
          legalRepository: RemoteLegalRepository(apiClient: apiClient),
          googleIdTokenProvider: _FakeGoogleTokenProvider('fake-id-token'),
          uuid: const Uuid(),
        );

        final reg = await repo.registerWithEmail(
          EmailRegistrationRequest(
            nickname: 'Rafi',
            email: 'rafi@seporsee.id',
            password: 'kata-sandi-yang-sangat-aman-2026',
            legalConsent: AuthLegalConsent(
              termsVersion: AuthLegalConsent.currentTermsVersion,
              privacyVersion: AuthLegalConsent.currentPrivacyVersion,
              acceptedAt: now,
            ),
          ),
        );
        expect(reg, isA<Success<AuthRegistrationResult>>());
        expect(repo.activeChallengeId, '11111111-1111-4111-8111-111111111111');

        final resent = await repo.resendEmailOtp(email: 'rafi@seporsee.id');
        expect(resent, isA<Success<EmailOtpDispatchResult>>());
        expect(repo.activeChallengeId, '22222222-2222-4222-8222-222222222222');

        final verified = await repo.verifyEmailOtp(email: 'rafi@seporsee.id', code: '123456');
        expect(verified, isA<Success<EmailOtpVerificationResult>>());
        expect((await sessionStorage.readSession())?.accessToken, 'acc-1');
        expect(repo.activeChallengeId, isNull);
      },
    );

    test(
      'RemoteSplashStartupRepository mengarahkan sesuai onboardingStep dari GET /v1/me',
      () async {
        final now = DateTime.now().toUtc();
        final storage = InMemorySessionStorage(
          initialSession: AuthSession(
            accountId: '33333333-3333-4333-8333-333333333333',
            accessToken: 'acc-live',
            refreshToken: 'ref-live',
            accessExpiresAt: now.add(const Duration(minutes: 15)),
            refreshExpiresAt: now.add(const Duration(days: 30)),
          ),
        );
        final prefs = InMemoryAppPreferencesStorage(seenGettingStarted: true);

        final mockClient = MockClient((request) async {
          if (request.url.path == ApiEndpoints.me) {
            return http.Response(jsonEncode(<String, dynamic>{'onboardingStep': 2}), 200);
          }
          return http.Response('{}', 404);
        });

        final apiClient = SeporseeApiClient(
          baseUri: Uri.parse('http://127.0.0.1:8888'),
          httpClient: mockClient,
          sessionStorage: storage,
        );
        final splashRepo = RemoteSplashStartupRepository(
          apiClient: apiClient,
          sessionStorage: storage,
          preferencesStorage: prefs,
        );

        final outcome = await splashRepo.resolveStartup();
        expect(
          outcome,
          isA<SplashStartupReady>().having(
            (value) => value.destination,
            'destination',
            SplashDestination.onboardingAllergies,
          ),
        );
      },
    );
  });
}
