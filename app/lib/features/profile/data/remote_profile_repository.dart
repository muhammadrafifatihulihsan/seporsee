import '../../../../core/auth/session_storage.dart';
import '../../../../core/error/app_exception.dart';
import '../../../../core/error/result.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../../../core/network/seporsee_api_client.dart';
import '../../auth/data/remote_legal_repository.dart';
import '../../auth/domain/repositories/auth_repository.dart';
import '../domain/entities/user_profile.dart';
import '../domain/repositories/profile_repository.dart';

/// Implementasi HTTP nyata [ProfileRepository] yang terhubung ke `/v1/me*`,
/// `/v1/auth/logout`, dan `/v1/auth/google/link`.
final class RemoteProfileRepository implements ProfileRepository {
  /// Membuat [RemoteProfileRepository] dengan dependensi jaringan & autentikasi.
  RemoteProfileRepository({
    required this.apiClient,
    required this.authRepository,
    required this.legalRepository,
    required this.sessionStorage,
    required this.preferencesStorage,
    this.onSessionCleared,
  });

  /// Frasa konfirmasi wajib penghapusan akun sesuai `POST /v1/me/deletions`.
  static const String deleteConfirmationPhrase = 'HAPUS AKUN';

  /// Klien HTTP seporsee.
  final SeporseeApiClient apiClient;

  /// Repositori autentikasi untuk logout & tautan akun Google.
  final AuthRepository authRepository;

  /// Repositori legal untuk mengambil tanggal efektif dokumen aktif.
  final LegalRepository legalRepository;

  /// Penyimpanan terenkripsi untuk menghapus sesi setelah hapus akun.
  final SessionStorage sessionStorage;

  /// Penyimpanan preferensi perangkat per akun.
  final AppPreferencesStorage preferencesStorage;

  /// Callback pembersihan state sesi Riverpod saat keluar/hapus akun.
  final void Function()? onSessionCleared;

  UserProfile? _cachedProfile;

  @override
  Future<Result<UserProfile>> getProfile() async {
    try {
      final session = await sessionStorage.readSession();
      if (session == null) {
        _cachedProfile = null;
        return const Success<UserProfile>(
          UserProfile(
            id: '',
            displayName: '',
            email: '',
            avatarAssetPath: 'assets/illustrations/profil-kucing-pp.png',
            allergyStatus: AllergySelectionStatus.unanswered,
            allergies: <String>[],
            focuses: <NutritionFocus>[],
            explanationStyle: ExplanationStyle.unset,
            showHomeSummary: false,
            localPhotoCacheCount: 0,
            localPhotoCacheMb: 0,
            serverRetentionDays: 10,
            legalEffectiveDate: '5 Desember 2026',
            sessionStatus: ProfileSessionStatus.signedOut,
          ),
        );
      }
      final profileJson = await apiClient.getJson(ApiEndpoints.me);
      final summary = await _fetchDataSummaryBestEffort();
      final legalDate = await _fetchLegalDateBestEffort();
      final mapped = _mapProfile(
        profileJson,
        dataSummary: summary,
        legalEffectiveDate: legalDate,
      );
      _cachedProfile = mapped;
      return Success<UserProfile>(mapped);
    } on AppException catch (error) {
      return Failure<UserProfile>(error);
    } catch (error) {
      return Failure<UserProfile>(UnexpectedException(cause: error));
    }
  }

  @override
  Future<Result<UserProfile>> updateIdentity({required String displayName}) async {
    final trimmed = displayName.trim();
    if (trimmed.isEmpty) {
      return const Failure<UserProfile>(
        ValidationException(
          message: 'Nama tampilan tidak boleh kosong.',
          code: 'display_name_empty',
        ),
      );
    }
    if (trimmed.runes.length > 100) {
      return const Failure<UserProfile>(
        ValidationException(
          message: 'Nama tampilan maksimal 100 karakter.',
          code: 'display_name_too_long',
        ),
      );
    }

    try {
      final json = await apiClient.patchJson(
        ApiEndpoints.meProfile,
        body: <String, String>{'nickname': trimmed},
      );
      final mapped = _mapProfile(
        json,
        dataSummary: _cachedProfile?.dataSummary,
        legalEffectiveDate: _cachedProfile?.legalEffectiveDate,
      );
      _cachedProfile = mapped;
      return Success<UserProfile>(mapped);
    } on AppException catch (error) {
      return Failure<UserProfile>(error);
    } catch (error) {
      return Failure<UserProfile>(UnexpectedException(cause: error));
    }
  }

  @override
  Future<Result<UserProfile>> updateAllergies({
    required AllergySelectionStatus status,
    required List<String> allergies,
  }) async {
    try {
      final payload = AllergenApiMapper.toApiPayload(status: status, allergies: allergies);
      final json = await apiClient.patchJson(
        ApiEndpoints.mePreferences,
        body: <String, dynamic>{'allergies': payload},
      );
      final mapped = _mapProfile(
        json,
        dataSummary: _cachedProfile?.dataSummary,
        legalEffectiveDate: _cachedProfile?.legalEffectiveDate,
      );
      _cachedProfile = mapped;
      return Success<UserProfile>(mapped);
    } on AppException catch (error) {
      return Failure<UserProfile>(error);
    } catch (error) {
      return Failure<UserProfile>(UnexpectedException(cause: error));
    }
  }

  @override
  Future<Result<UserProfile>> updatePreferences({
    required List<NutritionFocus> focuses,
    required ExplanationStyle explanationStyle,
    required bool showHomeSummary,
    int? onboardingStep,
  }) async {
    try {
      final body = <String, dynamic>{
        'focuses': focuses.map((item) => item.apiValue).toList(growable: false),
        'explanationStyle': explanationStyle.apiValue,
        'showHomeSummary': showHomeSummary,
        'onboardingStep': ?onboardingStep,
      };
      final json = await apiClient.patchJson(ApiEndpoints.mePreferences, body: body);
      final mapped = _mapProfile(
        json,
        dataSummary: _cachedProfile?.dataSummary,
        legalEffectiveDate: _cachedProfile?.legalEffectiveDate,
      );
      _cachedProfile = mapped;
      return Success<UserProfile>(mapped);
    } on AppException catch (error) {
      return Failure<UserProfile>(error);
    } catch (error) {
      return Failure<UserProfile>(UnexpectedException(cause: error));
    }
  }

  @override
  Future<Result<UserProfile>> saveOnboardingProgress({
    List<NutritionFocus>? focuses,
    AllergySelectionStatus? allergyStatus,
    List<String>? allergies,
    ExplanationStyle? explanationStyle,
    bool? showHomeSummary,
    required int onboardingStep,
  }) async {
    try {
      final body = <String, dynamic>{
        'onboardingStep': onboardingStep.clamp(1, 4),
        if (focuses != null)
          'focuses': focuses.map((item) => item.apiValue).toList(growable: false),
        if (allergyStatus != null)
          'allergies': AllergenApiMapper.toApiPayload(
            status: allergyStatus,
            allergies: allergies ?? const <String>[],
          ),
        if (explanationStyle != null) 'explanationStyle': explanationStyle.apiValue,
        'showHomeSummary': ?showHomeSummary,
      };
      final json = await apiClient.patchJson(ApiEndpoints.mePreferences, body: body);
      final mapped = _mapProfile(
        json,
        dataSummary: _cachedProfile?.dataSummary,
        legalEffectiveDate: _cachedProfile?.legalEffectiveDate,
      );
      _cachedProfile = mapped;
      return Success<UserProfile>(mapped);
    } on AppException catch (error) {
      return Failure<UserProfile>(error);
    } catch (error) {
      return Failure<UserProfile>(UnexpectedException(cause: error));
    }
  }

  @override
  Future<Result<UserProfile>> clearLocalPhotoCache() async {
    final current = _cachedProfile;
    if (current == null) {
      return getProfile();
    }
    final updated = current.copyWith(localPhotoCacheCount: 0, localPhotoCacheMb: 0);
    _cachedProfile = updated;
    return Success<UserProfile>(updated);
  }

  @override
  Future<Result<UserProfile>> deleteAllServerMedia() async {
    try {
      await apiClient.deleteJson(ApiEndpoints.meMedia);
      return await getProfile();
    } on AppException catch (error) {
      return Failure<UserProfile>(error);
    } catch (error) {
      return Failure<UserProfile>(UnexpectedException(cause: error));
    }
  }

  @override
  Future<Result<UserProfile>> linkGoogleAccount() async {
    final linked = await authRepository.linkGoogleAccount();
    return switch (linked) {
      Success<String>() => getProfile(),
      Failure<String>(:final exception) => Failure<UserProfile>(exception),
    };
  }

  @override
  Future<Result<UserProfile>> signOut() async {
    await authRepository.logout();
    final previous = _cachedProfile;
    _cachedProfile = null;
    if (previous != null) {
      return Success<UserProfile>(
        previous.copyWith(
          sessionStatus: ProfileSessionStatus.signedOut,
          localPhotoCacheCount: 0,
          localPhotoCacheMb: 0,
        ),
      );
    }
    return const Success<UserProfile>(
      UserProfile(
        id: '',
        displayName: '',
        email: '',
        avatarAssetPath: 'assets/illustrations/profil-kucing-pp.png',
        allergyStatus: AllergySelectionStatus.unanswered,
        allergies: <String>[],
        focuses: <NutritionFocus>[],
        explanationStyle: ExplanationStyle.unset,
        showHomeSummary: false,
        localPhotoCacheCount: 0,
        localPhotoCacheMb: 0,
        serverRetentionDays: 10,
        legalEffectiveDate: '5 Desember 2026',
        sessionStatus: ProfileSessionStatus.signedOut,
      ),
    );
  }

  @override
  Future<Result<UserProfile>> restoreDemoSession() async {
    return getProfile();
  }

  @override
  Future<Result<UserProfile>> deleteAccount({
    required String confirmationPhrase,
    String? password,
  }) async {
    if (confirmationPhrase.trim().toUpperCase() != deleteConfirmationPhrase) {
      return const Failure<UserProfile>(
        ValidationException(
          message: 'Ketik HAPUS AKUN untuk mengonfirmasi penghapusan akun permanen.',
          code: 'delete_confirmation_mismatch',
        ),
      );
    }

    try {
      final body = <String, dynamic>{
        'confirmation': deleteConfirmationPhrase,
        if (password != null && password.isNotEmpty) 'password': password,
      };
      final response = await apiClient.postJson(ApiEndpoints.meDeletions, body: body);
      final receipt = AccountDeletionReceipt.fromJson(response);

      final existingSession = await sessionStorage.readSession();
      await sessionStorage.clearSession();
      if (existingSession != null) {
        await preferencesStorage.clearAccountState(existingSession.accountId);
      }
      onSessionCleared?.call();

      final base = _cachedProfile;
      _cachedProfile = null;
      return Success<UserProfile>(
        (base ??
                const UserProfile(
                  id: '',
                  displayName: '',
                  email: '',
                  avatarAssetPath: 'assets/illustrations/profil-kucing-pp.png',
                  allergyStatus: AllergySelectionStatus.unanswered,
                  allergies: <String>[],
                  focuses: <NutritionFocus>[],
                  explanationStyle: ExplanationStyle.unset,
                  showHomeSummary: false,
                  localPhotoCacheCount: 0,
                  localPhotoCacheMb: 0,
                  serverRetentionDays: 10,
                  legalEffectiveDate: '5 Desember 2026',
                  sessionStatus: ProfileSessionStatus.deleted,
                ))
            .copyWith(
              sessionStatus: ProfileSessionStatus.deleted,
              allergies: const <String>[],
              focuses: const <NutritionFocus>[],
              localPhotoCacheCount: 0,
              localPhotoCacheMb: 0,
              deletionReceipt: receipt,
            ),
      );
    } on AppException catch (error) {
      return Failure<UserProfile>(error);
    } catch (error) {
      return Failure<UserProfile>(UnexpectedException(cause: error));
    }
  }

  @override
  Future<Result<AccountDeletionReceipt>> checkDeletionStatus(String receiptToken) async {
    try {
      final json = await apiClient.getJson(
        ApiEndpoints.meDeletionStatus,
        authenticated: false,
        headers: <String, String>{'x-deletion-receipt': receiptToken},
      );
      return Success<AccountDeletionReceipt>(
        AccountDeletionReceipt.fromJson(json, fallbackToken: receiptToken),
      );
    } on AppException catch (error) {
      return Failure<AccountDeletionReceipt>(error);
    } catch (error) {
      return Failure<AccountDeletionReceipt>(UnexpectedException(cause: error));
    }
  }

  Future<AccountDataSummary?> _fetchDataSummaryBestEffort() async {
    try {
      final json = await apiClient.getJson(ApiEndpoints.meDataSummary);
      return AccountDataSummary.fromJson(json);
    } catch (_) {
      return null;
    }
  }

  Future<String?> _fetchLegalDateBestEffort() async {
    final result = await legalRepository.getCurrentDocuments();
    return result.valueOrNull?.terms.effectiveDate;
  }

  UserProfile _mapProfile(
    Map<String, dynamic> json, {
    AccountDataSummary? dataSummary,
    String? legalEffectiveDate,
  }) {
    final focusesRaw = (json['focuses'] as List<dynamic>? ?? const <dynamic>[]).cast<String>();
    final focuses = <NutritionFocus>[
      for (final code in focusesRaw) ?NutritionFocus.fromApiValue(code),
    ];
    final allergiesParsed = AllergenApiMapper.fromApiJson(
      json['allergies'] as Map<String, dynamic>?,
    );
    return UserProfile(
      id: json['accountId'] as String,
      displayName: json['nickname'] as String,
      email: json['email'] as String,
      avatarAssetPath: 'assets/illustrations/profil-kucing-pp.png',
      allergyStatus: allergiesParsed.status,
      allergies: allergiesParsed.allergies,
      focuses: List<NutritionFocus>.unmodifiable(focuses),
      explanationStyle: ExplanationStyle.fromApiValue(json['explanationStyle'] as String?),
      showHomeSummary: json['showHomeSummary'] as bool? ?? false,
      localPhotoCacheCount: _cachedProfile?.localPhotoCacheCount ?? 0,
      localPhotoCacheMb: _cachedProfile?.localPhotoCacheMb ?? 0,
      serverRetentionDays: 10,
      legalEffectiveDate: legalEffectiveDate ?? '5 Desember 2026',
      sessionStatus: ProfileSessionStatus.active,
      onboardingStep: (json['onboardingStep'] as num?)?.toInt() ?? 4,
      hasPassword: json['hasPassword'] as bool? ?? true,
      googleLinked: json['googleLinked'] as bool? ?? false,
      dataSummary: dataSummary,
    );
  }
}
