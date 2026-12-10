import '../../../../core/error/app_exception.dart';
import '../../../../core/error/result.dart';
import '../domain/entities/user_profile.dart';
import '../domain/repositories/profile_repository.dart';

/// Implementasi awal [ProfileRepository] berbasis memori dengan data contoh seporsee.
///
/// Menyediakan perilaku deterministik untuk layar Profil Saya (Desain 17) sebelum
/// integrasi langsung ke endpoint `/v1/me` pada backend Fastify disambungkan.
final class InMemoryProfileRepository implements ProfileRepository {
  /// Membuat [InMemoryProfileRepository] dengan opsional [initialProfile].
  InMemoryProfileRepository({UserProfile? initialProfile})
    : _profile = initialProfile ?? _defaultDemoProfile();

  /// Frasa konfirmasi wajib sebelum penghapusan akun dijalankan (selaras API).
  static const String deleteConfirmationPhrase = 'HAPUS AKUN';

  UserProfile _profile;

  static UserProfile _defaultDemoProfile() {
    return UserProfile(
      id: 'usr_demo_rafi',
      displayName: 'Rafi Pradipta',
      email: 'rafi@seporsee.id',
      avatarAssetPath: 'assets/illustrations/profil-kucing-pp.png',
      allergyStatus: AllergySelectionStatus.hasAllergies,
      allergies: List<String>.unmodifiable(
        const <String>['Kacang tanah', 'Udang & kerang', 'Wijen'],
      ),
      focuses: List<NutritionFocus>.unmodifiable(
        const <NutritionFocus>[NutritionFocus.dailyNutrition],
      ),
      explanationStyle: ExplanationStyle.concise,
      showHomeSummary: true,
      localPhotoCacheCount: 4,
      localPhotoCacheMb: 3.2,
      serverRetentionDays: 10,
      legalEffectiveDate: '5 Desember 2026',
      sessionStatus: ProfileSessionStatus.active,
    );
  }

  @override
  Future<Result<UserProfile>> getProfile() async {
    return Success<UserProfile>(_profile);
  }

  @override
  Future<Result<UserProfile>> updateIdentity({required String displayName}) async {
    if (_profile.sessionStatus != ProfileSessionStatus.active) {
      return const Failure<UserProfile>(
        ValidationException(
          message: 'Sesi akun tidak aktif. Silakan masuk kembali terlebih dahulu.',
          code: 'session_inactive',
        ),
      );
    }

    final trimmed = displayName.trim();
    if (trimmed.length < 2) {
      return const Failure<UserProfile>(
        ValidationException(
          message: 'Nama panggilan minimal terdiri dari 2 karakter.',
          code: 'display_name_too_short',
        ),
      );
    }
    if (trimmed.length > 50) {
      return const Failure<UserProfile>(
        ValidationException(
          message: 'Nama panggilan maksimal 50 karakter.',
          code: 'display_name_too_long',
        ),
      );
    }

    _profile = _profile.copyWith(displayName: trimmed);
    return Success<UserProfile>(_profile);
  }

  @override
  Future<Result<UserProfile>> updateAllergies({
    required AllergySelectionStatus status,
    required List<String> allergies,
  }) async {
    if (_profile.sessionStatus != ProfileSessionStatus.active) {
      return const Failure<UserProfile>(
        ValidationException(
          message: 'Sesi akun tidak aktif. Silakan masuk kembali terlebih dahulu.',
          code: 'session_inactive',
        ),
      );
    }

    if (status == AllergySelectionStatus.noneReported) {
      _profile = _profile.copyWith(
        allergyStatus: AllergySelectionStatus.noneReported,
        allergies: const <String>[],
      );
      return Success<UserProfile>(_profile);
    }

    final normalized = <String>[];
    final seenLower = <String>{};
    for (final raw in allergies) {
      final clean = raw.trim();
      if (clean.isEmpty) {
        continue;
      }
      if (clean.length > 40) {
        return const Failure<UserProfile>(
          ValidationException(
            message: 'Nama bahan alergi maksimal 40 karakter.',
            code: 'allergen_too_long',
          ),
        );
      }
      final key = clean.toLowerCase();
      if (seenLower.add(key)) {
        normalized.add(clean);
      }
    }

    final resolvedStatus = normalized.isEmpty
        ? AllergySelectionStatus.unanswered
        : AllergySelectionStatus.hasAllergies;

    _profile = _profile.copyWith(
      allergyStatus: resolvedStatus,
      allergies: normalized,
    );
    return Success<UserProfile>(_profile);
  }

  @override
  Future<Result<UserProfile>> updatePreferences({
    required List<NutritionFocus> focuses,
    required ExplanationStyle explanationStyle,
    required bool showHomeSummary,
    int? onboardingStep,
  }) async {
    if (_profile.sessionStatus != ProfileSessionStatus.active) {
      return const Failure<UserProfile>(
        ValidationException(
          message: 'Sesi akun tidak aktif. Silakan masuk kembali terlebih dahulu.',
          code: 'session_inactive',
        ),
      );
    }

    final uniqueFocuses = <NutritionFocus>[];
    for (final focus in focuses) {
      if (!uniqueFocuses.contains(focus)) {
        uniqueFocuses.add(focus);
      }
    }

    _profile = _profile.copyWith(
      focuses: uniqueFocuses,
      explanationStyle: explanationStyle,
      showHomeSummary: showHomeSummary,
      onboardingStep: onboardingStep ?? _profile.onboardingStep,
    );
    return Success<UserProfile>(_profile);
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
    _profile = _profile.copyWith(
      focuses: focuses ?? _profile.focuses,
      allergyStatus: allergyStatus ?? _profile.allergyStatus,
      allergies: allergies ?? _profile.allergies,
      explanationStyle: explanationStyle ?? _profile.explanationStyle,
      showHomeSummary: showHomeSummary ?? _profile.showHomeSummary,
      onboardingStep: onboardingStep,
    );
    return Success<UserProfile>(_profile);
  }

  @override
  Future<Result<UserProfile>> deleteAllServerMedia() async {
    final currentSummary = _profile.dataSummary;
    _profile = _profile.copyWith(
      dataSummary: currentSummary == null
          ? null
          : AccountDataSummary(
              journalEntryCount: currentSummary.journalEntryCount,
              activeMediaCount: 0,
              expiredMediaCount: currentSummary.expiredMediaCount,
              conversationCount: currentSummary.conversationCount,
            ),
    );
    return Success<UserProfile>(_profile);
  }

  @override
  Future<Result<UserProfile>> linkGoogleAccount() async {
    _profile = _profile.copyWith(googleLinked: true);
    return Success<UserProfile>(_profile);
  }

  @override
  Future<Result<UserProfile>> clearLocalPhotoCache() async {
    _profile = _profile.copyWith(
      localPhotoCacheCount: 0,
      localPhotoCacheMb: 0,
    );
    return Success<UserProfile>(_profile);
  }

  @override
  Future<Result<UserProfile>> signOut() async {
    _profile = _profile.copyWith(
      sessionStatus: ProfileSessionStatus.signedOut,
      localPhotoCacheCount: 0,
      localPhotoCacheMb: 0,
    );
    return Success<UserProfile>(_profile);
  }

  @override
  Future<Result<UserProfile>> restoreDemoSession() async {
    _profile = _defaultDemoProfile();
    return Success<UserProfile>(_profile);
  }

  @override
  Future<Result<UserProfile>> deleteAccount({
    required String confirmationPhrase,
    String? password,
  }) async {
    if (_profile.sessionStatus != ProfileSessionStatus.active) {
      return const Failure<UserProfile>(
        ValidationException(
          message: 'Sesi tidak valid untuk menghapus akun. Silakan masuk kembali.',
          code: 'session_invalid',
        ),
      );
    }

    final normalized = confirmationPhrase.trim().toUpperCase();
    if (normalized != deleteConfirmationPhrase && normalized != 'HAPUS') {
      return const Failure<UserProfile>(
        ValidationException(
          message: 'Ketik HAPUS AKUN untuk mengonfirmasi penghapusan akun dan data.',
          code: 'delete_confirmation_mismatch',
        ),
      );
    }

    final now = DateTime.now().toUtc();
    _profile = _profile.copyWith(
      sessionStatus: ProfileSessionStatus.deleted,
      allergies: const <String>[],
      focuses: const <NutritionFocus>[],
      localPhotoCacheCount: 0,
      localPhotoCacheMb: 0,
      deletionReceipt: AccountDeletionReceipt(
        receiptToken: 'demo-receipt',
        status: 'completed',
        requestedAt: now,
        completedAt: now,
        expiresAt: now.add(const Duration(days: 7)),
      ),
    );
    return Success<UserProfile>(_profile);
  }

  @override
  Future<Result<AccountDeletionReceipt>> checkDeletionStatus(String receiptToken) async {
    final now = DateTime.now().toUtc();
    return Success<AccountDeletionReceipt>(
      AccountDeletionReceipt(
        receiptToken: receiptToken,
        status: 'completed',
        requestedAt: now,
        completedAt: now,
        expiresAt: now.add(const Duration(days: 7)),
      ),
    );
  }
}
