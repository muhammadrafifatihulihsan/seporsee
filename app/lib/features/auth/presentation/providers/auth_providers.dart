import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/app_env.dart';
import '../../../../core/network/network_providers.dart';
import '../../data/google_id_token_provider.dart';
import '../../data/remote_auth_repository.dart';
import '../../data/remote_legal_repository.dart';
import '../../domain/entities/auth_registration.dart';
import '../../domain/entities/legal_documents.dart';
import '../../domain/repositories/auth_repository.dart';

/// Provider adaptor Google ID Token (memakai Google Sign-In native bila `GOOGLE_SERVER_CLIENT_ID` terisi).
final Provider<GoogleIdTokenProvider> googleIdTokenProvider = Provider<GoogleIdTokenProvider>(
  (ref) => AppEnv.googleServerClientId.trim().isNotEmpty
      ? const NativeGoogleIdTokenProvider(serverClientId: AppEnv.googleServerClientId)
      : const UnconfiguredGoogleIdTokenProvider(),
);

/// Provider repositori dokumen hukum aktif (`GET /v1/legal/current`).
final Provider<LegalRepository> legalRepositoryProvider = Provider<LegalRepository>(
  (ref) => RemoteLegalRepository(apiClient: ref.watch(apiClientProvider)),
);

/// Provider asinkron yang memuat dokumen Syarat & Ketentuan dan Privasi aktif dari server.
final FutureProvider<LegalDocumentsBundle?> currentLegalDocumentsProvider =
    FutureProvider<LegalDocumentsBundle?>((ref) async {
      final result = await ref.watch(legalRepositoryProvider).getCurrentDocuments();
      return result.valueOrNull;
    });

/// Provider untuk [AuthRepository] aktif yang terhubung ke backend Fastify `/v1/auth/*`.
final Provider<AuthRepository> authRepositoryProvider = Provider<AuthRepository>(
  (ref) => RemoteAuthRepository(
    apiClient: ref.watch(apiClientProvider),
    sessionStorage: ref.watch(sessionStorageProvider),
    preferencesStorage: ref.watch(appPreferencesStorageProvider),
    legalRepository: ref.watch(legalRepositoryProvider),
    googleIdTokenProvider: ref.watch(googleIdTokenProvider),
    uuid: ref.watch(uuidProvider),
    onSessionChanged: (session) {
      ref.read(authSessionProvider.notifier).syncFromStorage(session);
    },
  ),
);

/// Provider durasi jeda awal (detik) sebelum pengguna dapat mengirim ulang OTP.
final Provider<int> otpResendCooldownSecondsProvider = Provider<int>(
  (ref) => OtpChallengePolicy.resendCooldownSeconds,
);
